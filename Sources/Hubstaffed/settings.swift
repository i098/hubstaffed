import AppKit
import GameplayKit
import SwiftUI

let hubstaffBundleID = "com.netsoft.Hubstaff"
let hubstaffSettingsURL = FileManager.default.homeDirectoryForCurrentUser
    .appendingPathComponent("Library/Application Support/Hubstaff/settings.json")

/// Hubstaff's own "Show icon in" preference.
enum HubstaffDock {
    enum Location: String {
        case both = "0"
        case menuBarOnly = "1"
        case dockOnly = "2"
    }

    private static func load() -> [String: Any]? {
        guard let data = try? Data(contentsOf: hubstaffSettingsURL) else { return nil }
        return try? JSONSerialization.jsonObject(with: data) as? [String: Any]
    }

    static var location: Location {
        let client = load()?["client"] as? [String: Any]
        let preferences = client?["preferences"] as? [String: Any]
        return Location(rawValue: preferences?["taskbar_behavior"] as? String ?? "") ?? .both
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

    /// Hubstaff reads the setting at launch and rewrites the file while running, so it must be closed for the edit.
    /// Returns an error message, or nil on success. Blocks; call off the main thread, with tracking stopped.
    static func setLocation(_ location: Location) -> String? {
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
        preferences["taskbar_behavior"] = location.rawValue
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
    enum StartMode: String { case off, automatic, reminder }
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
        ])
    }

    struct Event {
        let action: Action
        let date: Date
    }

    let mode: StartMode
    let stopEnabled: Bool
    let start, end, startRange, endRange: Int
    let weekdaysOnly: Bool
    let seed: UInt64
    let calendar: Calendar
    let today: Date

    init(now: Date, calendar: Calendar = .current) {
        let defaults = UserDefaults.standard
        mode = StartMode(rawValue: defaults.string(forKey: Self.startModeKey) ?? "") ?? .off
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
        if due.action == .stop || (due.action == .start && UserDefaults.standard.bool(forKey: stopEnabledKey)) {
            return due.action
        }
        return now.timeIntervalSince(due.date) < 3600 ? due.action : nil
    }
}

final class DockModel: ObservableObject {
    @Published var location = HubstaffDock.location
    @Published var pending: HubstaffDock.Location?
    @Published var applying = false

    var selection: HubstaffDock.Location { pending ?? location }

    func request(_ value: HubstaffDock.Location) {
        pending = value == location ? nil : value
    }
}

struct SettingsView: View {
    @ObservedObject var dock: DockModel
    @ObservedObject var utility: DisplayUtility
    let onDockChange: () -> Void

    @AppStorage(Schedule.startModeKey) private var startMode = Schedule.StartMode.off
    @AppStorage(Schedule.startMinutesKey) private var startMinutes = 9 * 60
    @AppStorage(Schedule.stopEnabledKey) private var autoStopEnabled = false
    @AppStorage(Schedule.stopMinutesKey) private var autoStopMinutes = 17 * 60
    @AppStorage(Schedule.weekdaysOnlyKey) private var weekdaysOnly = true
    @AppStorage(Schedule.startRangeKey) private var startRange = 60
    @AppStorage(Schedule.endRangeKey) private var endRange = 60

    var body: some View {
        Form {
            Section("Hubstaff icons") {
                iconToggle("Hide Hubstaff’s menu bar timer", when: .dockOnly)
                iconToggle("Hide Hubstaff from Dock", when: .menuBarOnly)
                if dock.pending != nil {
                    Text(dock.applying ? "Updating Hubstaff…" : "Applies when the timer stops")
                        .font(.callout).foregroundStyle(.secondary)
                }
            }
            .disabled(dock.applying)
            Section("Schedule") {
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
                Toggle("Weekdays only", isOn: $weekdaysOnly)
                    .disabled(startMode == .off && !autoStopEnabled)
                if startMode != .off || autoStopEnabled {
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
                HStack {
                    Text(utility.status).foregroundStyle(.secondary)
                    Spacer()
                    Button("Open Log") { utility.openLog() }
                    Button("Restart") { utility.restart() }.disabled(!utility.running && utility.error == nil)
                }
                if let error = utility.error {
                    Text(error).foregroundStyle(.red)
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 440)
        .fixedSize()
    }

    private func iconToggle(_ title: String, when location: HubstaffDock.Location) -> some View {
        Toggle(title, isOn: Binding(
            get: { dock.selection == location },
            set: { enabled in
                dock.request(enabled ? location : .both)
                onDockChange()
            }))
        .help("Hubstaff must keep at least one icon visible. Hubstaffed’s timer stays in the menu bar.")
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
