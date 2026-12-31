import Foundation
import Combine

struct LoginItem {
    let label: String
    let executable: String
    let directory: URL

    static let current = LoginItem(
        label: Bundle.main.bundleIdentifier!, executable: Bundle.main.executableURL!.path,
        directory: FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/LaunchAgents"))

    var file: URL { directory.appendingPathComponent(label + ".plist") }

    private var agent: [String: Any]? {
        guard let data = try? Data(contentsOf: file),
              let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
              plist["Label"] as? String == label,
              plist["ProgramArguments"] as? [String] == [executable] else { return nil }
        return plist
    }

    var enabled: Bool { agent?["RunAtLoad"] as? Bool == true }

    func setEnabled(_ value: Bool) throws {
        let files = FileManager.default
        if files.fileExists(atPath: file.path) && agent == nil {
            throw CocoaError(.fileWriteFileExists, userInfo: [NSFilePathErrorKey: file.path])
        }
        guard enabled != value else { return }
        if value {
            let plist: [String: Any] = ["Label": label, "ProgramArguments": [executable],
                                       "RunAtLoad": true, "ProcessType": "Interactive"]
            let data = try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)
            try files.createDirectory(at: directory, withIntermediateDirectories: true)
            try data.write(to: file, options: .atomic)
        } else {
            // Removing the next login's job must not stop the running timer.
            try files.removeItem(at: file)
        }
    }
}

enum TimerFormat: String, Codable, CaseIterable {
    case compact = "0:00:00"
    case clock = "00:00:00"
    case minutes = "00:00"
    case hundredths = "0.00hr"
    case tenths = "0.0hr"
    case hidden = "Icon only"

    static let key = "timerFormat"
    static var current: Self { Self(rawValue: UserDefaults.standard.string(forKey: key) ?? "") ?? .compact }

    func title(seconds: Int?) -> String {
        if self == .hidden { return "" }
        guard let seconds else { return "–:––" }
        let hours = seconds / 3600, minutes = seconds / 60 % 60
        switch self {
        case .compact: return String(format: "%d:%02d:%02d", hours, minutes, seconds % 60)
        case .clock: return String(format: "%02d:%02d:%02d", hours, minutes, seconds % 60)
        case .minutes: return String(format: "%02d:%02d", hours, minutes)
        case .hundredths: return String(format: "%.2fhr", Double(seconds) / 3600)
        case .tenths: return String(format: "%.1fhr", Double(seconds) / 3600)
        case .hidden: return ""
        }
    }
}

struct Configuration: Codable, Equatable {
    var icons = HubstaffDock.Location.dockOnly
    var login = false
    var mode = Schedule.StartMode.off
    var start = 9 * 60
    var stopEnabled = false
    var end = 17 * 60
    var startRange = 0
    var endRange = 0
    var weekdaysOnly = false
    var pointer = false
    var prompts = false
    var weekly: WeeklyPlan?
    var timerFormat: TimerFormat?
    var backgroundStart: Bool?

    var summary: String {
        func time(_ minutes: Int) -> String { String(format: "%02d:%02d", minutes / 60, minutes % 60) }
        var parts: [String] = []
        if let weekly, weekly.enabled {
            parts.append("\(weekly.hours.formatted()) h/week · \(weekly.style.rawValue.capitalized)")
        } else {
            if mode != .off { parts.append((mode == .reminder ? "Remind " : "Start ") + time(start)) }
            if stopEnabled { parts.append("Stop " + time(end)) }
        }
        if parts.isEmpty { parts.append("Schedule off") }
        if login { parts.append("Login") }
        if pointer || prompts { parts.append("Display Utility") }
        return parts.joined(separator: " · ")
    }

    static func capture(icons: HubstaffDock.Location, login: Bool, utility: DisplayUtility) -> Configuration {
        let schedule = Schedule(now: Date())
        return Configuration(icons: icons, login: login, mode: schedule.mode, start: schedule.start,
                             stopEnabled: schedule.stopEnabled, end: schedule.end,
                             startRange: schedule.startRange / 60, endRange: schedule.endRange / 60,
                             weekdaysOnly: schedule.weekdaysOnly, pointer: utility.pointer, prompts: utility.prompts,
                             weekly: schedule.weekly, timerFormat: .current, backgroundStart: BackgroundStart.enabled)
    }

    func apply(dock: DockModel, utility: DisplayUtility) {
        let defaults = UserDefaults.standard
        defaults.set(mode.rawValue, forKey: Schedule.startModeKey)
        defaults.set(start, forKey: Schedule.startMinutesKey)
        defaults.set(stopEnabled, forKey: Schedule.stopEnabledKey)
        defaults.set(end, forKey: Schedule.stopMinutesKey)
        defaults.set(startRange, forKey: Schedule.startRangeKey)
        defaults.set(endRange, forKey: Schedule.endRangeKey)
        defaults.set(weekdaysOnly, forKey: Schedule.weekdaysOnlyKey)
        (weekly ?? WeeklyPlan()).store()
        defaults.set((timerFormat ?? .compact).rawValue, forKey: TimerFormat.key)
        defaults.set(backgroundStart ?? false, forKey: BackgroundStart.key)
        if utility.pointer != pointer { utility.pointer = pointer }
        if utility.prompts != prompts { utility.prompts = prompts }
        dock.request(icons)
    }
}

final class Configurations: ObservableObject {
    private static let key = "savedConfigurations"
    private let item: LoginItem
    @Published private(set) var login: Bool
    @Published private(set) var saved: [String: Configuration] = [:]
    @Published var error: String?

    init(item: LoginItem = .current) {
        self.item = item
        login = item.enabled
    }

    func prepare(dock: DockModel, utility: DisplayUtility) {
        let defaults = UserDefaults.standard
        let upgrading = defaults.object(forKey: Schedule.seedKey) != nil || login
        Schedule.registerDefaults()
        do {
            if let data = defaults.data(forKey: Self.key) {
                saved = try PropertyListDecoder().decode([String: Configuration].self, from: data)
            } else {
                if upgrading {
                    saved["My settings"] = .capture(icons: dock.selection, login: login, utility: utility)
                } else {
                    Configuration().apply(dock: dock, utility: utility)
                }
                try persist(saved)
            }
        } catch {
            self.error = error.localizedDescription
        }
    }

    func refreshLogin() { login = item.enabled }

    func setLogin(_ enabled: Bool) throws {
        try item.setEnabled(enabled)
        refreshLogin()
    }

    func rename(_ original: String, to name: String) throws {
        guard let config = saved[original], saved[name] == nil, !name.isEmpty, name.count <= 64 else { return }
        var values = saved
        values[original] = nil
        values[name] = config
        try persist(values)
    }

    func persist(_ values: [String: Configuration]) throws {
        let data = try PropertyListEncoder().encode(values)
        UserDefaults.standard.set(data, forKey: Self.key)
        saved = values
    }
}
