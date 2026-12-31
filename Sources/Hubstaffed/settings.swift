import AppKit
import GameplayKit
import SwiftUI

let appName = Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? ProcessInfo.processInfo.processName
let hubstaffBundleID = "com.netsoft.Hubstaff"
let hubstaffSettingsURL = FileManager.default.homeDirectoryForCurrentUser
    .appendingPathComponent("Library/Application Support/Hubstaff/settings.json")

enum HubstaffMenuControl {
    static var hidden: Bool { UserDefaults.standard.bool(forKey: "hubstaffMenuControlHidden") }

    static func setHidden(_ hide: Bool) -> String? {
        let action = hide ? "off" : "on"
        let instructions = "In System Settings → Menu Bar → Menu Bar Controls, turn Hubstaff \(action). Leave the companion timer on."
        guard let url = URL(string: "x-apple.systempreferences:com.apple.ControlCenter-Settings.extension"),
              NSWorkspace.shared.open(url) else { return instructions }

        let trusted = AXIsProcessTrusted()
        if !trusted || !updateControl(allowed: !hide) {
            let confirmed = DispatchQueue.main.sync {
                let alert = NSAlert()
                alert.messageText = "Turn Hubstaff \(action) in Menu Bar Controls"
                alert.informativeText = instructions + (trusted ? "" : "\n\nAllow Accessibility for \(appName) to do this automatically.")
                alert.addButton(withTitle: "I turned it \(action)")
                alert.addButton(withTitle: "Cancel")
                NSApp.activate(ignoringOtherApps: true)
                return alert.runModal() == .alertFirstButtonReturn
            }
            guard confirmed else { return "Hubstaff’s menu bar setting was not confirmed." }
        }
        UserDefaults.standard.set(hide, forKey: "hubstaffMenuControlHidden")
        return nil
    }

    private static func attribute(_ element: AXUIElement, _ key: String) -> AnyObject? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, key as CFString, &value) == .success else { return nil }
        return value
    }

    private static func children(_ element: AXUIElement) -> [AXUIElement] {
        attribute(element, kAXChildrenAttribute) as? [AXUIElement] ?? []
    }

    private static func find(_ root: AXUIElement, _ role: String, _ label: String? = nil) -> AXUIElement? {
        if attribute(root, kAXRoleAttribute) as? String == role,
           label == nil || [kAXTitleAttribute, kAXDescriptionAttribute, kAXValueAttribute].contains(where: {
               attribute(root, $0) as? String == label
           }) { return root }
        for child in children(root) {
            if let match = find(child, role, label) { return match }
        }
        return nil
    }

    private static func waitFor<T>(_ read: () -> T?) -> T? {
        let deadline = Date(timeIntervalSinceNow: 4)
        repeat {
            if let result = read() { return result }
            Thread.sleep(forTimeInterval: 0.1)
        } while Date() < deadline
        return nil
    }

    private static func press(_ element: AXUIElement) -> Bool {
        AXUIElementPerformAction(element, kAXPressAction as CFString) == .success
    }

    private static func updateControl(allowed: Bool) -> Bool {
        guard let window = waitFor({ () -> AXUIElement? in
            guard let app = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.systempreferences").first else {
                return nil
            }
            return find(AXUIElementCreateApplication(app.processIdentifier), kAXWindowRole, "Menu Bar")
        }) else { return false }
        let openedHere = find(window, kAXSheetRole) == nil
        if openedHere {
            guard let button = waitFor({ find(window, kAXButtonRole, "Menu Bar Controls…") }), press(button) else {
                return false
            }
        }
        guard let sheet = waitFor({ find(window, kAXSheetRole) }),
              let label = waitFor({ find(sheet, kAXStaticTextRole, "Hubstaff") }),
              let parent = attribute(label, kAXParentAttribute), CFGetTypeID(parent) == AXUIElementGetTypeID() else {
            return false
        }

        // Settings exposes a flat list of alternating labels and switches, including “Hubstaff Timer”.
        let items = children(parent as! AXUIElement)
        let matches = items.indices.filter { attribute(items[$0], kAXValueAttribute) as? String == "Hubstaff" }
        guard matches.count == 1, let i = matches.first, i + 1 < items.count,
              attribute(items[i + 1], kAXRoleAttribute) as? String == kAXCheckBoxRole else { return false }
        let control = items[i + 1]
        guard let current = attribute(control, kAXValueAttribute) as? Bool else { return false }
        if current != allowed {
            guard press(control), waitFor({ attribute(control, kAXValueAttribute) as? Bool == allowed ? true : nil }) != nil else {
                return false
            }
        }
        if openedHere, let done = find(sheet, kAXButtonRole, "Done") { _ = press(done) }
        return true
    }
}

enum HubstaffDock {
    enum Location: String, Codable {
        case both = "0"
        case menuBarOnly = "1"
        case dockOnly = "2"
        case neither = "3"

        var hideMenu: Bool { self == .dockOnly || self == .neither }
        var hideDock: Bool { self == .menuBarOnly || self == .neither }
        var native: Location { self == .neither ? .menuBarOnly : self }

        init(hideMenu: Bool, hideDock: Bool) {
            self = hideMenu ? (hideDock ? .neither : .dockOnly) : (hideDock ? .menuBarOnly : .both)
        }
    }

    private static func load() -> [String: Any]? {
        guard let data = try? Data(contentsOf: hubstaffSettingsURL) else { return nil }
        return try? JSONSerialization.jsonObject(with: data) as? [String: Any]
    }

    static var nativeLocation: Location {
        let client = load()?["client"] as? [String: Any]
        let preferences = client?["preferences"] as? [String: Any]
        return Location(rawValue: preferences?["taskbar_behavior"] as? String ?? "") ?? .both
    }

    static var location: Location {
        let native = nativeLocation.native
        return Location(hideMenu: native.hideMenu || HubstaffMenuControl.hidden, hideDock: native.hideDock)
    }

    /// Checks processes rather than NSRunningApplication: Hubstaff also has an unregistered child process,
    /// which outlives the main one briefly and saves the settings file on its way out.
    static var isRunning: Bool {
        let executable = hubstaffURL.appendingPathComponent("Contents/MacOS/Hubstaff").path
        var pids = [pid_t](repeating: 0, count: Int(proc_listallpids(nil, 0)) + 64)
        let count = proc_listallpids(&pids, Int32(pids.count * MemoryLayout<pid_t>.size))
        var path = [CChar](repeating: 0, count: 4096)
        return pids.prefix(Int(max(count, 0))).contains {
            proc_pidpath($0, &path, UInt32(path.count)) > 0 && String(cString: path) == executable
        }
    }

    static func updateMenuControl(for location: Location) -> String? {
        if location == .neither { return HubstaffMenuControl.setHidden(true) }
        if !location.hideMenu && HubstaffMenuControl.hidden { return HubstaffMenuControl.setHidden(false) }
        return nil
    }

    /// Hubstaff rewrites its preferences on quit. Wait for both processes before saving.
    static func setNativeLocation(_ location: Location) -> String? {
        guard nativeLocation != location.native else { return nil }
        let wasRunning = isRunning
        NSRunningApplication.runningApplications(withBundleIdentifier: hubstaffBundleID).forEach { $0.terminate() }
        let deadline = Date(timeIntervalSinceNow: 15)
        while isRunning {
            if Date() > deadline { return "Hubstaff did not quit, so its setting was not changed." }
            Thread.sleep(forTimeInterval: 0.2)
        }
        defer {
            if wasRunning {
                let configuration = NSWorkspace.OpenConfiguration()
                configuration.activates = false
                NSWorkspace.shared.openApplication(at: hubstaffURL, configuration: configuration)
            }
        }
        guard var root = load(), var client = root["client"] as? [String: Any],
              var preferences = client["preferences"] as? [String: Any] else {
            return "Hubstaff's settings file could not be read."
        }
        preferences["taskbar_behavior"] = location.native.rawValue
        client["preferences"] = preferences
        root["client"] = client
        do {
            try JSONSerialization.data(withJSONObject: root, options: [.prettyPrinted, .withoutEscapingSlashes])
                .write(to: hubstaffSettingsURL, options: .atomic)
            return nil
        } catch {
            return "Hubstaff's settings file could not be saved: \(error.localizedDescription)"
        }
    }
}

struct Schedule: Equatable {
    enum StartMode: String, Codable { case off, automatic, reminder }
    enum Action { case start, remind, stop }

    static let startModeKey = "startMode"
    static let startMinutesKey = "reminderMinutes"
    static let stopEnabledKey = "autoStopEnabled"
    static let stopMinutesKey = "autoStopMinutes"
    static let weekdaysOnlyKey = "weekdaysOnly"
    static let startRangeKey = "startRangeMinutes"
    static let endRangeKey = "endRangeMinutes"
    static let seedKey = "scheduleSeed"

    static func registerDefaults() {
        let defaults = UserDefaults.standard
        let mode: StartMode = defaults.bool(forKey: "reminderEnabled") ? .reminder : .off
        if defaults.object(forKey: seedKey) == nil {
            defaults.set(Int.random(in: 1...Int.max), forKey: seedKey)
        }
        defaults.register(defaults: [
            startModeKey: mode.rawValue, startMinutesKey: 9 * 60,
            stopMinutesKey: 17 * 60, weekdaysOnlyKey: true,
            startRangeKey: 60, endRangeKey: 60,
            WeeklyPlan.hoursKey: WeeklyPlan().hours, WeeklyPlan.startKey: WeeklyPlan().start,
        ])
    }

    struct Event {
        let action: Action
        let date: Date
    }

    let mode: StartMode
    let weekly: WeeklyPlan
    let stopEnabled: Bool
    let start, end, startRange, endRange: Int
    let weekdaysOnly: Bool
    let seed: UInt64
    let calendar: Calendar
    let today: Date

    init(now: Date, calendar: Calendar = .current) {
        let defaults = UserDefaults.standard
        mode = StartMode(rawValue: defaults.string(forKey: Self.startModeKey) ?? "") ?? .off
        weekly = WeeklyPlan.current()
        stopEnabled = defaults.bool(forKey: Self.stopEnabledKey)
        start = defaults.integer(forKey: Self.startMinutesKey)
        end = defaults.integer(forKey: Self.stopMinutesKey)
        startRange = defaults.integer(forKey: Self.startRangeKey) * 60
        endRange = defaults.integer(forKey: Self.endRangeKey) * 60
        weekdaysOnly = defaults.bool(forKey: Self.weekdaysOnlyKey)
        seed = UInt64(defaults.integer(forKey: Self.seedKey))
        self.calendar = calendar
        today = calendar.startOfDay(for: now)
    }

    // Keep the draws stable across restarts, even when a shift crosses midnight.
    func events() -> [Event] {
        if weekly.enabled {
            return [-7, 0, 7].flatMap { offset in
                let anchor = calendar.date(byAdding: .day, value: offset, to: today)!
                return weekly.shifts(containing: anchor, calendar: calendar, weekdaysOnly: weekdaysOnly, seed: seed)
                    .flatMap { [Event(action: .start, date: $0.start), Event(action: .stop, date: $0.end)] }
            }
        }
        guard mode != .off || stopEnabled else { return [] }
        var nominal: [Event] = []
        let overnight = mode != .off && end < start
        for offset in -7...5 {
            guard let day = calendar.date(byAdding: .day, value: offset, to: today),
                  !weekdaysOnly || !calendar.isDateInWeekend(day) else { continue }
            func time(_ minutes: Int, on date: Date) -> Date {
                calendar.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: date)!
            }
            if mode != .off && (!stopEnabled || start != end) {
                nominal.append(Event(action: mode == .automatic ? .start : .remind, date: time(start, on: day)))
            }
            if stopEnabled {
                let stopDay = overnight ? calendar.date(byAdding: .day, value: 1, to: day)! : day
                nominal.append(Event(action: .stop, date: time(end, on: stopDay)))
            }
        }

        return nominal.indices.compactMap { i in
            let event = nominal[i]
            let isStop = event.action == .stop
            let limit = isStop ? endRange : startRange
            let day = calendar.ordinality(of: .day, in: .era, for: event.date)!
            let source = GKMersenneTwisterRandomSource(seed: seed ^ UInt64(2 * day + (isStop ? 1 : 0)))
            // Reserve half the gap for each neighbour so even short shifts stay ordered.
            var early = limit, late = limit
            if i > 0 {
                let gap = Int(event.date.timeIntervalSince(nominal[i - 1].date))
                if gap == 0 && !isStop { return nil }
                early = min(early, max(0, (gap - 1) / 2))
            }
            if i + 1 < nominal.count {
                let gap = Int(nominal[i + 1].date.timeIntervalSince(event.date))
                if gap == 0 && !isStop { return nil }
                late = min(late, max(0, (gap - 1) / 2))
            }
            let seconds = source.nextInt(upperBound: early + late + 1) - early
            return Event(action: event.action, date: event.date.addingTimeInterval(Double(seconds)))
        }
    }

    private static var cached: (schedule: Schedule, events: [Event])?

    static func events(near now: Date) -> [Event] {
        let schedule = Schedule(now: now)
        if let cached, cached.schedule == schedule { return cached.events }
        let events = schedule.events()
        cached = (schedule, events)
        return events
    }

    static func action(after previous: Date, through now: Date) -> Action? {
        guard let due = events(near: now).last(where: { $0.date <= now }), due.date > previous else { return nil }
        if due.action == .stop || (due.action == .start && (UserDefaults.standard.bool(forKey: stopEnabledKey)
            || UserDefaults.standard.bool(forKey: WeeklyPlan.enabledKey))) {
            return due.action
        }
        return now.timeIntervalSince(due.date) < 3600 ? due.action : nil
    }
}

final class DockModel: ObservableObject {
    @Published var location = HubstaffDock.location
    @Published var pending = UserDefaults.standard.string(forKey: "pendingIconLocation")
        .flatMap(HubstaffDock.Location.init(rawValue:)) {
        didSet { UserDefaults.standard.set(pending?.rawValue, forKey: "pendingIconLocation") }
    }
    @Published var applying = false

    var selection: HubstaffDock.Location { pending ?? location }

    func request(_ value: HubstaffDock.Location) {
        pending = value == location ? nil : value
    }
}

struct SettingsView: View {
    @ObservedObject var dock: DockModel
    @ObservedObject var utility: DisplayUtility
    @ObservedObject var configurations: Configurations
    @ObservedObject var progress: WeeklyProgress
    let onDockChange: () -> Void

    // Command Line Tools ship the State property wrapper but not the SwiftUI macro plugin.
    private typealias ViewState<Value> = SwiftUI.State<Value>
    @ViewState private var showSaved = false
    @ViewState private var name = ""
    @ViewState private var deleting: String?
    @ViewState private var resetting = false
    @ViewState private var replacing = false
    @ViewState private var renaming: String?
    @ViewState private var newName = ""
    @FocusState private var editingName: Bool
    @ViewState private var preview = false
    @ViewState private var hoursText = ""
    @FocusState private var editingHours: Bool
    @AppStorage(TimerFormat.key) private var timerFormat = TimerFormat.compact
    @AppStorage(BackgroundStart.key) private var backgroundStart = false

    @AppStorage(WeeklyPlan.enabledKey) private var weeklyEnabled = false
    @AppStorage(WeeklyPlan.hoursKey) private var weeklyHours = WeeklyPlan().hours
    @AppStorage(WeeklyPlan.startKey) private var weeklyStart = WeeklyPlan().start
    @AppStorage(WeeklyPlan.styleKey) private var weeklyStyle = WeeklyPlan.Style.structured

    @AppStorage(Schedule.startModeKey) private var startMode = Schedule.StartMode.off
    @AppStorage(Schedule.startMinutesKey) private var startMinutes = 9 * 60
    @AppStorage(Schedule.stopEnabledKey) private var autoStopEnabled = false
    @AppStorage(Schedule.stopMinutesKey) private var autoStopMinutes = 17 * 60
    @AppStorage(Schedule.weekdaysOnlyKey) private var weekdaysOnly = true
    @AppStorage(Schedule.startRangeKey) private var startRange = 60
    @AppStorage(Schedule.endRangeKey) private var endRange = 60

    var body: some View {
        VStack(spacing: 0) {
            Picker("Page", selection: $showSaved) {
                Text("Settings").tag(false)
                Text("Saved configurations").tag(true)
            }
            .labelsHidden().pickerStyle(.segmented).padding(.horizontal, 20).padding(.top, 12)
            if showSaved { savedPage } else { settingsPage }
            Divider()
            HStack {
                Button("Restore Defaults…") { resetting = true }
                    .disabled(dock.applying)
                Spacer()
                if showSaved {
                    Button("Back to Settings") { showSaved = false }
                } else {
                    Button("Save Current…") { showSaved = true }
                }
            }
            .padding(.horizontal, 20).padding(.vertical, 12)
        }
        .frame(width: 464, height: min(768, (NSScreen.main?.visibleFrame.height ?? 800) - 56))
        .alert("Restore defaults?", isPresented: $resetting) {
            Button("Cancel", role: .cancel) {}
            Button("Restore Defaults", role: .destructive) { apply(Configuration()) }
        } message: {
            Text("Only Hide Hubstaff’s menu bar timer will stay on. Saved configurations won’t change.")
        }
        .alert("Could not update settings", isPresented: Binding(
            get: { configurations.error != nil }, set: { if !$0 { configurations.error = nil } })) {
            Button("OK") {}
        } message: { Text(configurations.error ?? "") }
    }

    private var backgroundNeedsAccess: Bool {
        backgroundStart && !utility.hasAppAccess
    }

    private var permissionHelp: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(utility.accessStillDenied ? "macOS still denies access" : "Accessibility access needed", systemImage: "lock")
                .font(.headline)
            Text(utility.accessStillDenied
                 ? "If \(appName) is already listed, remove its old entry. Use Show in Finder, then add this copy with +."
                 : "Allow \(appName) in \(DisplayUtility.permissionPane). If it’s missing, use + to add the app.")
                .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            HStack {
                Button("Open System Settings") { utility.openPermissions() }
                Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([Bundle.main.bundleURL]) }
                Button("Check Again") { utility.checkAccess(onReturn: false) }
            }
        }
    }

    private var settingsPage: some View {
        Form {
            Section("General") {
                Toggle("Start at login", isOn: Binding(
                    get: { configurations.login },
                    set: { enabled in
                        do { try configurations.setLogin(enabled) }
                        catch { configurations.error = error.localizedDescription }
                    }))
                Toggle("Keep Hubstaff in the background on start", isOn: $backgroundStart)
                if backgroundNeedsAccess { permissionHelp }
                Picker("Menu bar time", selection: $timerFormat) {
                    ForEach(TimerFormat.allCases, id: \.self) { format in
                        Text(format.rawValue).tag(format)
                    }
                }
                Toggle("Hide Hubstaff’s menu bar timer", isOn: Binding(
                    get: { dock.selection.hideMenu },
                    set: { requestIcons(hideMenu: $0, hideDock: dock.selection.hideDock) }))
                Toggle("Hide Hubstaff from Dock", isOn: Binding(
                    get: { dock.selection.hideDock },
                    set: { requestIcons(hideMenu: dock.selection.hideMenu, hideDock: $0) }))
                if dock.pending != nil {
                    Text(dock.applying ? "Updating Hubstaff…" : "Applies when the timer stops")
                        .font(.callout).foregroundStyle(.secondary)
                }
            }
            .disabled(dock.applying)
            Section("Schedule") {
                Toggle("Weekly target", isOn: $weeklyEnabled)
                    .onChange(of: weeklyEnabled) { enabled in
                        if enabled { onDockChange() }
                    }
                if weeklyEnabled {
                    weeklySettings
                } else {
                    dailySettings
                }
                Toggle("Weekdays only", isOn: Binding(
                    get: { weekdaysOnly },
                    set: { enabled in
                        weeklyHours = min(weeklyHours, WeeklyPlan.maximumHours(weekdaysOnly: enabled))
                        weekdaysOnly = enabled
                    }))
                    .disabled(!weeklyEnabled && startMode == .off && !autoStopEnabled)
                if weeklyEnabled || startMode != .off || autoStopEnabled {
                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        if let next = Schedule.events(near: context.date).first(where: { $0.date > context.date }) {
                            let label = next.action == .stop ? "Next stop" : next.action == .start ? "Next start" : "Next reminder"
                            LabeledContent(label, value: next.date.formatted(.dateTime.weekday().hour().minute().second()))
                                .monospacedDigit()
                        }
                    }
                }
            }
            Section("Display Utility") {
                Toggle("Move pointer without clicking", isOn: $utility.pointer)
                Toggle("Accept “Keep Idle Time” in Hubstaff", isOn: $utility.prompts)
                if utility.pointer || utility.prompts {
                    Text("Only while tracking, within 30 seconds of keyboard activity.")
                        .font(.callout).foregroundStyle(.secondary)
                }
                if utility.needsAccess && !backgroundNeedsAccess {
                    permissionHelp
                } else if utility.needsAccess {
                    HStack {
                        Text("Accessibility access needed")
                        Spacer()
                        Button("Open System Settings") { utility.openPermissions() }
                    }
                } else {
                    HStack {
                        Text(utility.status).foregroundStyle(.secondary)
                        Spacer()
                        Button("Open Log") { utility.openLog() }
                        Button("Restart") { utility.restart() }.disabled(!utility.running && utility.error == nil)
                    }
                }
                if let error = utility.error {
                    Text(error).foregroundStyle(.red)
                }
            }
        }
        .formStyle(.grouped)
    }

    @ViewBuilder private var dailySettings: some View {
        row("Start time", minutes: $startMinutes, enabled: startMode != .off) {
            Picker("At start", selection: $startMode) {
                Text("Off").tag(Schedule.StartMode.off)
                Text("Start timer").tag(Schedule.StartMode.automatic)
                Text("Remind me").tag(Schedule.StartMode.reminder)
            }
        }
        row("End time", minutes: $autoStopMinutes, enabled: autoStopEnabled) {
            Picker("At end", selection: $autoStopEnabled) {
                Text("Off").tag(false)
                Text("Stop timer").tag(true)
            }
        }
        offset("Start offset", minutes: $startRange, enabled: startMode != .off)
        offset("End offset", minutes: $endRange, enabled: autoStopEnabled)
        if startMode != .off && autoStopEnabled && autoStopMinutes <= startMinutes {
            Text(autoStopMinutes == startMinutes ? "Times match. Only the timer stop will run." : "Ends the next day.")
                .font(.callout).foregroundStyle(.secondary)
        }
    }

    @ViewBuilder private var weeklySettings: some View {
        let limit = WeeklyPlan.maximumHours(weekdaysOnly: weekdaysOnly)
        let parsed = WeeklyPlan.parseHours(hoursText, limit: limit)
        LabeledContent("Tracked this week") {
            let done = progress.seconds.map { (Double($0) / 3600).formatted(.number.precision(.fractionLength(2))) }
            Text("\(done ?? "Unavailable") / \(weeklyHours.formatted()) h").monospacedDigit()
        }
        HStack {
            Text("Hours per week")
            Spacer()
            TextField("Hours per week", text: Binding(
                get: { editingHours ? hoursText : weeklyHours.formatted() },
                set: { text in
                    hoursText = text
                    if let value = WeeklyPlan.parseHours(text, limit: limit) { weeklyHours = value }
                }))
                .labelsHidden().focused($editingHours)
                .textFieldStyle(.roundedBorder).multilineTextAlignment(.trailing)
                .monospacedDigit().frame(width: 78)
                .onChange(of: editingHours) { editing in
                    if editing { hoursText = weeklyHours.formatted() }
                }
                .onSubmit { if parsed != nil { editingHours = false } }
            Stepper("Adjust hours", value: $weeklyHours, in: 0.01...limit, step: 1)
                .labelsHidden()
                .onChange(of: weeklyHours) { value in
                    if parsed != value { hoursText = value.formatted() }
                }
        }
        if editingHours && parsed == nil {
            Text("Enter 0.01–\(limit.formatted()) hours, up to two decimal places.").foregroundStyle(.secondary)
        }
        Picker("Daily times", selection: $weeklyStyle) {
            Text("Structured").tag(WeeklyPlan.Style.structured)
            Text("Randomized").tag(WeeklyPlan.Style.randomized)
        }
        .pickerStyle(.segmented)
        row("Preferred start", minutes: $weeklyStart, enabled: true) { EmptyView() }
        DisclosureGroup("Daily auto-start and stop", isExpanded: $preview) {
            TimelineView(.everyMinute) { context in
                let schedule = Schedule(now: context.date)
                let shifts = schedule.weekly.shifts(containing: context.date, calendar: schedule.calendar,
                                                    weekdaysOnly: weekdaysOnly, seed: schedule.seed)
                ForEach(shifts, id: \.start) { shift in
                    let time = Date.FormatStyle.dateTime.hour().minute().second()
                    LabeledContent(shift.start.formatted(.dateTime.weekday(.wide)),
                                   value: "\(shift.start.formatted(time)) – \(shift.end.formatted(time))")
                        .monospacedDigit()
                }
            }
            Text("Planned time only. Starts move earlier if needed to finish the same day.")
                .font(.callout).foregroundStyle(.secondary)
        }
    }

    private var renameTarget: String { newName.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var savedPage: some View {
        Form {
            Section("Save current settings") {
                HStack {
                    TextField("Configuration name", text: $name, prompt: Text("Configuration name")).labelsHidden()
                        .textFieldStyle(.roundedBorder)
                        .disabled(renaming != nil)
                    Button("Save") {
                        if configurations.saved[trimmedName] != nil { replacing = true }
                        else { save() }
                    }
                    .disabled(trimmedName.isEmpty || trimmedName.count > 64 || dock.applying || renaming != nil)
                }
                if trimmedName.count > 64 {
                    Text("Use 64 characters or fewer.").foregroundStyle(.secondary)
                }
            }
            Section("Saved configurations") {
                if configurations.saved.isEmpty {
                    Text("No saved configurations").foregroundStyle(.secondary)
                }
                ForEach(configurations.saved.keys.sorted(), id: \.self) { key in
                    if let config = configurations.saved[key] {
                        if renaming == key {
                            renameRow(key)
                        } else {
                            HStack {
                                VStack(alignment: .leading, spacing: 3) {
                                    Button {
                                        newName = key
                                        renaming = key
                                    } label: {
                                        HStack(spacing: 5) {
                                            Text(key).lineLimit(2).truncationMode(.middle)
                                            Image(systemName: "pencil").foregroundStyle(.secondary)
                                        }
                                    }
                                    .buttonStyle(.plain)
                                    .help("Rename configuration")
                                    .accessibilityLabel("Rename \(key)")
                                    Text(config.summary).font(.callout).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Button("Apply") { apply(config) }.disabled(dock.applying)
                                Button { deleting = key } label: {
                                    Image(systemName: "trash")
                                }
                                .accessibilityLabel("Delete \(key)")
                            }
                        }
                    }
                }
            }
        }
        .formStyle(.grouped)
        .onDisappear { renaming = nil }
        .alert("Replace “\(trimmedName)”?", isPresented: $replacing) {
            Button("Cancel", role: .cancel) {}
            Button("Replace", role: .destructive) { save() }
        }
        .alert("Delete “\(deleting ?? "")”?", isPresented: Binding(
            get: { deleting != nil }, set: { if !$0 { deleting = nil } }), presenting: deleting) { key in
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                var values = configurations.saved
                values[key] = nil
                do { try configurations.persist(values) }
                catch { configurations.error = error.localizedDescription }
            }
        } message: { _ in Text("Your active settings won’t change.") }
    }

    @ViewBuilder private func renameRow(_ key: String) -> some View {
        let taken = configurations.saved[renameTarget] != nil
        HStack {
            TextField("New name", text: $newName)
                .labelsHidden().textFieldStyle(.roundedBorder)
                .focused($editingName)
                .onAppear { editingName = true }
            Button("Cancel") { renaming = nil }.keyboardShortcut(.cancelAction)
            Button("Rename") {
                do {
                    try configurations.rename(key, to: renameTarget)
                    renaming = nil
                } catch { configurations.error = error.localizedDescription }
            }
            .keyboardShortcut(.defaultAction)
            .disabled(renameTarget.isEmpty || renameTarget.count > 64 || taken)
        }
        if taken && key != renameTarget {
            Text("That name is already in use.").foregroundStyle(.secondary)
        } else if renameTarget.count > 64 {
            Text("Use 64 characters or fewer.").foregroundStyle(.secondary)
        }
    }

    private func save() {
        var values = configurations.saved
        values[trimmedName] = .capture(icons: dock.selection, login: configurations.login, utility: utility)
        do {
            try configurations.persist(values)
            name = ""
        } catch { configurations.error = error.localizedDescription }
    }

    private func apply(_ config: Configuration) {
        do {
            try configurations.setLogin(config.login)
            config.apply(dock: dock, utility: utility)
            showSaved = false
            onDockChange()
        } catch { configurations.error = error.localizedDescription }
    }

    private func requestIcons(hideMenu: Bool, hideDock: Bool) {
        dock.request(.init(hideMenu: hideMenu, hideDock: hideDock))
        onDockChange()
    }

    private func offset(_ title: String, minutes: Binding<Int>, enabled: Bool) -> some View {
        Stepper(value: minutes, in: 0...60) {
            LabeledContent(title, value: minutes.wrappedValue == 0 ? "Off" : "±\(minutes.wrappedValue) min")
                .monospacedDigit()
        }
        .disabled(!enabled)
    }

    private func row(_ title: String, minutes: Binding<Int>, enabled: Bool,
                     @ViewBuilder action: () -> some View) -> some View {
        HStack {
            Text(title)
            Spacer()
            DatePicker(title, selection: Binding(
                get: { Calendar.current.date(bySettingHour: minutes.wrappedValue / 60, minute: minutes.wrappedValue % 60, second: 0, of: Date()) ?? Date() },
                set: {
                    let c = Calendar.current.dateComponents([.hour, .minute], from: $0)
                    minutes.wrappedValue = c.hour! * 60 + c.minute!
                }), displayedComponents: .hourAndMinute)
                .labelsHidden()
                .disabled(!enabled)
            action().labelsHidden().pickerStyle(.menu).frame(width: 120)
        }
    }
}
