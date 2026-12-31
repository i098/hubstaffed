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
print("Passed: hide either native icon, switch pending locations and cancel")
