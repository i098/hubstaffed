import Foundation
import GameplayKit

struct WeeklyPlan: Codable, Equatable {
    enum Style: String, Codable { case structured, randomized }

    static let enabledKey = "weeklyEnabled"
    static let hoursKey = "weeklyHours"
    static let styleKey = "weeklyStyle"
    static let startKey = "weeklyStart"

    var enabled = false
    var hours = 40.0
    var style = Style.structured
    var start = 9 * 60

    static func current() -> WeeklyPlan {
        let defaults = UserDefaults.standard
        return WeeklyPlan(enabled: defaults.bool(forKey: enabledKey),
                          hours: defaults.double(forKey: hoursKey),
                          style: Style(rawValue: defaults.string(forKey: styleKey) ?? "") ?? .structured,
                          start: defaults.integer(forKey: startKey))
    }

    func store() {
        let defaults = UserDefaults.standard
        defaults.set(enabled, forKey: Self.enabledKey)
        defaults.set(hours, forKey: Self.hoursKey)
        defaults.set(style.rawValue, forKey: Self.styleKey)
        defaults.set(start, forKey: Self.startKey)
    }

    // Leave a gap between days, including on a 23-hour daylight saving day.
    static func maximumHours(weekdaysOnly: Bool) -> Double { weekdaysOnly ? 114 : 160 }

    static func parseHours(_ text: String, limit: Double, locale: Locale = .current) -> Double? {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: locale.decimalSeparator ?? ".", with: ".")
        if let dot = value.firstIndex(of: "."), value[dot...].count > 3 { return nil }
        guard let number = Double(value), (0.01...limit).contains(number),
              value.allSatisfy({ $0.isNumber || $0 == "." }) else { return nil }
        return number
    }

    func shifts(containing date: Date, calendar: Calendar, weekdaysOnly: Bool, seed: UInt64) -> [DateInterval] {
        let day = calendar.startOfDay(for: date)
        let sinceMonday = (calendar.component(.weekday, from: day) + 5) % 7
        let monday = calendar.date(byAdding: .day, value: -sinceMonday, to: day)!
        let count = weekdaysOnly ? 5 : 7
        let seconds = Int((hours * 3600).rounded())
        let week = calendar.ordinality(of: .day, in: .era, for: monday)!
        let random = GKMersenneTwisterRandomSource(seed: seed ^ UInt64(week))
        let average = seconds / count
        var lengths = (0..<count).map { average + ($0 < seconds % count ? 1 : 0) }

        if style == .randomized {
            // Move seconds between neighbours instead of drawing independent durations.
            let maxShift = min(3600, average / 3, (23 * 3600 - average - 2) / 2)
            for i in 1..<count {
                let shift = random.nextInt(upperBound: 2 * maxShift + 1) - maxShift
                lengths[i - 1] += shift
                lengths[i] -= shift
            }
        }

        return lengths.enumerated().map { index, length in
            let date = calendar.date(byAdding: .day, value: index, to: monday)!
            let bounds = calendar.dateInterval(of: .day, for: date)!
            let preferred = calendar.date(bySettingHour: start / 60, minute: start % 60, second: 0, of: date)!
            let jitter = style == .randomized ? random.nextInt(upperBound: 7201) - 3600 : 0
            let latest = bounds.end.addingTimeInterval(-Double(length) - 1)
            let startAt = max(bounds.start, min(preferred.addingTimeInterval(Double(jitter)), latest))
            return DateInterval(start: startAt, duration: Double(length))
        }
    }
}
