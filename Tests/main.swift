import Foundation

let hubstaffURL = URL(fileURLWithPath: "/Applications/Hubstaff.app")
let defaults = UserDefaults.standard
let domain = ProcessInfo.processInfo.processName
precondition(domain == "HubstaffedChecks")
defer { defaults.removePersistentDomain(forName: domain) }

func date(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
    Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
}

func expect(_ action: Schedule.Action?, from: Date, to: Date, line: UInt = #line) {
    let actual = Schedule.action(after: from, through: to)
    precondition(actual == action, "Line \(line): expected \(String(describing: action)), got \(String(describing: actual))")
}

defaults.removePersistentDomain(forName: domain)
defaults.set(217, forKey: Schedule.seedKey)
Schedule.registerDefaults()
let thursday = date(24, 12)
expect(nil, from: date(24, 0), to: date(24, 22))
defaults.set(0, forKey: Schedule.startRangeKey)
defaults.set(0, forKey: Schedule.endRangeKey)
defaults.set("reminder", forKey: Schedule.startModeKey)
expect(.remind, from: date(24, 8), to: date(24, 9))
expect(nil, from: date(24, 8), to: date(24, 11))
defaults.set("automatic", forKey: Schedule.startModeKey)
defaults.set(true, forKey: Schedule.stopEnabledKey)
expect(.start, from: date(24, 8), to: date(24, 9))
expect(nil, from: date(24, 9), to: date(24, 9, 1))
expect(.stop, from: date(24, 8), to: date(24, 18))
expect(.start, from: date(24, 16), to: date(25, 12))
expect(nil, from: date(26, 0), to: date(27, 23))

defaults.set(60, forKey: Schedule.startRangeKey)
defaults.set(60, forKey: Schedule.endRangeKey)
let events = Schedule.events(near: thursday)
for action in [Schedule.Action.start, .stop] {
    let times = events.filter { $0.action == action }
    let offsets = times.map { event in
        let midnight = Calendar.current.startOfDay(for: event.date)
        return Int(event.date.timeIntervalSince(midnight)) - (action == .start ? 9 : 17) * 3600
    }
    precondition(offsets.allSatisfy { abs($0) <= 3600 })
    precondition(Set(offsets).count > 1 && offsets.contains { $0 % 60 != 0 })
    for event in times {
        expect(action, from: event.date.addingTimeInterval(-1), to: event.date)
        expect(nil, from: event.date, to: event.date.addingTimeInterval(1))
    }
}

defaults.set(1439, forKey: Schedule.startMinutesKey)
defaults.set(0, forKey: Schedule.stopMinutesKey)
for seed in 1...32 {
    defaults.set(seed, forKey: Schedule.seedKey)
    let friday = Schedule(now: date(25, 12)).events()
    let saturday = Schedule(now: date(26, 1)).events()
    for (a, b) in zip(friday, friday.dropFirst()) { precondition(a.date < b.date) }
    let midnight = date(26, 0)
    let overnight = friday.filter { abs($0.date.timeIntervalSince(midnight)) < 7200 }
    precondition(overnight.map(\.action) == [.start, .stop])
    for event in overnight { precondition(saturday.contains { $0.date == event.date }) }
}
print("Passed: exact and randomized schedules, sleep, overnight shifts and weekends")

precondition(KeyboardActivity.shouldMove(keyboard: 5, pointer: 600, sinceMove: 500))
precondition(!KeyboardActivity.shouldMove(keyboard: 120, pointer: 600, sinceMove: 500))
precondition(!KeyboardActivity.shouldMove(keyboard: 5, pointer: 2, sinceMove: 500))
precondition(!KeyboardActivity.shouldMove(keyboard: 5, pointer: 600, sinceMove: 5))
precondition(!PointerSafety.passive(role: "AXButton", actions: []))
precondition(!PointerSafety.passive(role: "AXGroup", actions: ["AXPress"]))
precondition(!PointerSafety.passive(role: "AXUnknown", actions: []))
var x = 0
func candidate() -> CGPoint {
    x += 1
    return CGPoint(x: x, y: 10)
}
let point = PointerSafety.destination(candidate: candidate, isSafe: { $0.x > 2 })
precondition(point == CGPoint(x: 3, y: 10))
precondition(PointerSafety.destination(candidate: candidate, isSafe: { _ in false }) == nil)
print("Passed: keyboard-only activity, cooldown and safe destination selection")

let icons = DockModel()
icons.location = .menuBarOnly
icons.request(.dockOnly)
precondition(icons.selection == .dockOnly && icons.location == .menuBarOnly)
icons.request(.menuBarOnly)
precondition(icons.pending == nil)
icons.request(.both)
precondition(icons.selection == .both)
icons.location = .both
icons.pending = nil
icons.request(.dockOnly)
precondition(icons.selection == .dockOnly)
icons.request(.menuBarOnly)
precondition(icons.selection == .menuBarOnly)
icons.request(.both)
precondition(icons.pending == nil)
icons.request(.init(hideMenu: icons.selection.hideMenu, hideDock: true))
precondition(icons.selection == .menuBarOnly)
icons.request(.init(hideMenu: true, hideDock: icons.selection.hideDock))
precondition(icons.selection == .neither && DockModel().selection == .neither)
icons.request(.init(hideMenu: icons.selection.hideMenu, hideDock: false))
precondition(icons.selection == .dockOnly)
icons.request(.init(hideMenu: icons.selection.hideMenu, hideDock: true))
precondition(icons.selection == .neither)
icons.request(.both)
print("Passed: hide both icons in either order, switch pending locations and cancel")

precondition(HubstaffDock.Location.neither.native == .menuBarOnly)
precondition(HubstaffDock.Location.menuBarOnly.native == .menuBarOnly)
precondition(HubstaffDock.Location.both.native == .both)
precondition(HubstaffDock.Location.dockOnly.native == .dockOnly)
print("Passed: both hidden uses Hubstaff’s supported menu-only mode, not a fourth native mode")

precondition(TimerCommand.resume.decision(tracking: true) == .unchanged)
precondition(TimerCommand.resume.decision(tracking: nil) == .unavailable)
precondition(TimerCommand.resume.decision(tracking: false) == .send)
precondition(TimerCommand.stop.decision(tracking: true) == .send)
precondition(TimerCommand.stop.decision(tracking: false) == .unchanged)
print("Passed: a running timer or missing status cannot trigger another resume")

let scratch = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
defer { try? FileManager.default.removeItem(at: scratch) }
let item = LoginItem(label: "test.timer", executable: "/Applications/Test Timer.app/Contents/MacOS/timer", directory: scratch)
let utility = DisplayUtility()
let profiles = Configurations(item: item)
defaults.removePersistentDomain(forName: domain)
let freshDock = DockModel()
freshDock.location = .menuBarOnly
profiles.prepare(dock: freshDock, utility: utility)
func snapshot(_ store: Configurations) -> Configuration {
    .capture(icons: freshDock.selection, login: store.login, utility: utility)
}
let clean = snapshot(profiles)
precondition(clean.icons == .dockOnly && !clean.login && clean.mode == .off && !clean.stopEnabled)
precondition(clean.weekly?.enabled == false)
precondition(clean.backgroundStart == false)
precondition(!clean.pointer && !clean.prompts && !clean.weekdaysOnly && clean.startRange == 0 && clean.endRange == 0)
precondition(profiles.saved.isEmpty && DockModel().pending == .dockOnly)

let work = Configuration(icons: .neither, login: true, mode: .automatic, start: 475, stopEnabled: true,
                         end: 1150, startRange: 14, endRange: 33, weekdaysOnly: true, pointer: true, prompts: true,
                         weekly: WeeklyPlan(enabled: true, hours: 37.5, style: .randomized, start: 510), timerFormat: .hidden,
                         backgroundStart: true)
try profiles.setLogin(true)
work.apply(dock: freshDock, utility: utility)
let agent = try PropertyListSerialization.propertyList(from: Data(contentsOf: item.file), format: nil) as! [String: Any]
precondition(agent["RunAtLoad"] as? Bool == true && agent["ProgramArguments"] as? [String] == [item.executable])
precondition(snapshot(profiles) == work)
let seed = defaults.integer(forKey: Schedule.seedKey)
try profiles.persist(["Original": work, "Taken": clean])
for invalid in ["", "Taken", String(repeating: "a", count: 65)] {
    try profiles.rename("Original", to: invalid)
    precondition(profiles.saved == ["Original": work, "Taken": clean])
}
try profiles.rename("Original", to: "勤務")
precondition(profiles.saved["Original"] == nil && profiles.saved["勤務"] == work)
try profiles.setLogin(false)
clean.apply(dock: freshDock, utility: utility)
precondition(!FileManager.default.fileExists(atPath: item.file.path) && snapshot(profiles) == clean)
let reopened = Configurations(item: item)
reopened.prepare(dock: freshDock, utility: utility)
precondition(reopened.saved["勤務"] == work && snapshot(reopened) == clean)
let restored = reopened.saved["勤務"]!
try reopened.setLogin(restored.login)
restored.apply(dock: freshDock, utility: utility)
try reopened.persist([:])
precondition(snapshot(reopened) == work && defaults.integer(forKey: Schedule.seedKey) == seed)
let afterDelete = Configurations(item: item)
afterDelete.prepare(dock: freshDock, utility: utility)
precondition(afterDelete.saved.isEmpty && snapshot(afterDelete) == work)

defaults.removeObject(forKey: "savedConfigurations")
defaults.removeObject(forKey: Schedule.startRangeKey)
defaults.removeObject(forKey: Schedule.endRangeKey)
let upgrade = Configurations(item: item)
let original = snapshot(upgrade)
upgrade.prepare(dock: freshDock, utility: utility)
precondition(original.startRange == 60 && original.endRange == 60)
precondition(upgrade.saved["My settings"] == original && snapshot(upgrade) == original)
let other = LoginItem(label: item.label, executable: "/other/timer", directory: scratch)
do {
    try other.setEnabled(true)
    preconditionFailure("Replaced an unrelated login item")
} catch { precondition(item.enabled) }
print("Passed: first launch, login item, settings migration, save, rename, reset, restore and delete")

let legacy = try PropertyListDecoder().decode(Configuration.self, from: PropertyListEncoder().encode(Configuration()))
legacy.apply(dock: freshDock, utility: utility)
precondition(!BackgroundStart.enabled)

let cache = scratch.appendingPathComponent("account")
try FileManager.default.createDirectory(at: cache, withIntermediateDirectories: true)
func writeRecords(_ file: String, _ items: String) throws {
    let xml = "<boost_serialization><items>\(items)</items></boost_serialization>"
    try Data(xml.utf8).write(to: cache.appendingPathComponent(file + ".xml"))
}
func duration(_ hours: Int, _ minutes: Int = 0) -> String {
    "<time_duration_hours>\(hours)</time_duration_hours><time_duration_minutes>\(minutes)</time_duration_minutes><time_duration_seconds>0</time_duration_seconds>"
}
func timestamp(_ day: String) -> String {
    "<ptime_date><date>\(day)</date></ptime_date><ptime_time_duration>\(duration(5))</ptime_time_duration>"
}
func period(_ group: Int, _ start: String, _ end: String, _ used: Int) -> String {
    "<item><limit_group_id>\(group)</limit_group_id><start_time>\(timestamp(start))</start_time><stop_time>\(timestamp(end))</stop_time><server_used>\(duration(used))</server_used></item>"
}
try writeRecords("Project", "<item><id>42</id><metadata><organization_id>7</organization_id></metadata><server_tracked>\(duration(1, 30))</server_tracked></item>")
try writeRecords("LimitGroup", "<item><organization_id>7</organization_id><group_id>1</group_id><project_id>0</project_id></item>")
let boundary = ISO8601DateFormatter().date(from: "2026-12-28T05:00:00Z")!
func tracked(_ now: Date, today: Int = 7200) -> Int? {
    WeeklyProgress.tracked(projectID: 42, today: today, now: now, root: scratch)
}
precondition(tracked(boundary) == nil)
try writeRecords("LimitPeriod", period(1, "20261221", "20261228", 40) + period(2, "20261228", "20270104", 99)
                 + period(1, "20261228", "20261229", 3) + period(1, "20261228", "20270104", 21))
precondition(tracked(boundary.addingTimeInterval(-1), today: 5400) == 40 * 3600)
precondition(tracked(boundary) == 21 * 3600)
precondition(tracked(boundary.addingTimeInterval(86400)) == 21 * 3600 + 1800)
precondition(tracked(boundary.addingTimeInterval(86400), today: 5400) == 21 * 3600)
precondition(tracked(boundary.addingTimeInterval(7 * 86400)) == nil)
print("Passed: actual weekly hours, matching group, unsynced time, rollover and missing totals")

var pacific = Calendar(identifier: .gregorian)
pacific.timeZone = TimeZone(identifier: "America/Los_Angeles")!
for (month, day) in [(3, 8), (11, 1), (12, 31)] {
    let anchor = pacific.date(from: DateComponents(year: 2026, month: month, day: day))!
    for weekdays in [true, false] {
        for hours in [0.01, 1, 37.5, 40, WeeklyPlan.maximumHours(weekdaysOnly: weekdays)] {
            for style in [WeeklyPlan.Style.structured, .randomized] {
                let plan = WeeklyPlan(enabled: true, hours: hours, style: style, start: hours == 40 ? 540 : 1439)
                let shifts = plan.shifts(containing: anchor, calendar: pacific, weekdaysOnly: weekdays, seed: 47)
                precondition(shifts.count == (weekdays ? 5 : 7))
                precondition(shifts.reduce(0.0) { $0 + $1.duration } == (hours * 3600).rounded())
                precondition(shifts == plan.shifts(containing: shifts[0].start, calendar: pacific, weekdaysOnly: weekdays, seed: 47))
                precondition(shifts.allSatisfy { $0.duration > 0 && pacific.isDate($0.start, inSameDayAs: $0.end) })
                precondition(zip(shifts, shifts.dropFirst()).allSatisfy { $0.end < $1.start })
                if style == .structured && hours == 40 && weekdays {
                    precondition(shifts.allSatisfy { pacific.component(.hour, from: $0.start) == 9 && pacific.component(.hour, from: $0.end) == 17 })
                } else if style == .randomized {
                    precondition(Set(shifts.map(\.duration)).count > 1)
                }
            }
        }
    }
}

for style in [WeeklyPlan.Style.structured, .randomized] {
    for weekdays in [false, true] {
        defaults.set(weekdays, forKey: Schedule.weekdaysOnlyKey)
        let plan = WeeklyPlan(enabled: true, hours: 40, style: style)
        plan.store()
        let shifts = plan.shifts(containing: thursday, calendar: .current, weekdaysOnly: weekdays, seed: UInt64(seed))
        for shift in shifts {
            expect(.start, from: shift.start.addingTimeInterval(-1), to: shift.start)
            expect(.stop, from: shift.end.addingTimeInterval(-1), to: shift.end)
            expect(nil, from: shift.end, to: shift.end.addingTimeInterval(1))
        }
        if weekdays { expect(nil, from: date(26, 0), to: date(27, 23)) }
    }
}
print("Passed: structured and randomized weekly totals, daylight saving, year boundary, daily start and stop")

precondition(WeeklyPlan.parseHours(" 37.5 ", limit: 114) == 37.5)
precondition(WeeklyPlan.parseHours("37,25", limit: 114, locale: Locale(identifier: "fr_FR")) == 37.25)
for invalid in ["", "-4", "1e1", "0", "114.01", "22.111", "nan", "inf", "1.2.3"] {
    precondition(WeeklyPlan.parseHours(invalid, limit: 114) == nil)
}
precondition(TimerFormat.compact.title(seconds: 3723) == "1:02:03")
precondition(TimerFormat.clock.title(seconds: 3723) == "01:02:03")
precondition(TimerFormat.minutes.title(seconds: 3723) == "01:02")
precondition(TimerFormat.tenths.title(seconds: 5400) == "1.5hr")
precondition(TimerFormat.hundredths.title(seconds: 4500) == "1.25hr")
precondition(TimerFormat.hidden.title(seconds: 0).isEmpty && TimerFormat.hidden.title(seconds: nil).isEmpty)
print("Passed: fractional hours, invalid input, timer precision and icon-only display")
