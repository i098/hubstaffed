import Foundation
import Combine

final class WeeklyProgress: ObservableObject {
    @Published var seconds: Int?

    static func tracked(projectID: Int, today: Int, now: Date = Date(),
                        root: URL = hubstaffSettingsURL.deletingLastPathComponent().appendingPathComponent("data/hubstaff.com")) -> Int? {
        guard let folders = try? FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: nil) else {
            return nil
        }
        for folder in folders {
            guard let project = records("Project", in: folder).first(where: { $0.text("id") == String(projectID) }),
                  let organization = project.child("metadata")?.text("organization_id"),
                  let syncedToday = project.child("server_tracked")?.durationSeconds else { continue }
            let groups = records("LimitGroup", in: folder).filter { $0.text("organization_id") == organization }
            let periods = records("LimitPeriod", in: folder)
            // An organization limit already includes the project's time. Never sum overlapping limits.
            for scope in ["0", String(projectID)] {
                let ids = Set(groups.filter { $0.text("project_id") == scope }.compactMap { $0.text("group_id") })
                for period in periods {
                    guard let id = period.text("limit_group_id"), ids.contains(id),
                          let start = period.child("start_time")?.timestamp, start <= now,
                          let end = period.child("stop_time")?.timestamp, now < end,
                          (167...169).contains(end.timeIntervalSince(start) / 3600),
                          let syncedWeek = period.child("server_used")?.durationSeconds else { continue }
                    let pending = min(max(0, today - syncedToday), Int(now.timeIntervalSince(start)))
                    return syncedWeek + pending
                }
            }
        }
        return nil
    }

    private static func records(_ name: String, in folder: URL) -> [XMLElement] {
        let file = folder.appendingPathComponent(name + ".xml")
        guard let data = try? Data(contentsOf: file),
              let document = try? XMLDocument(data: data, options: .nodeLoadExternalEntitiesNever) else { return [] }
        return document.rootElement()?.child("items")?.elements(forName: "item") ?? []
    }
}

private extension XMLElement {
    func child(_ name: String) -> XMLElement? { elements(forName: name).first }
    func text(_ name: String) -> String? { child(name)?.stringValue }

    var durationSeconds: Int? {
        guard text("is_special") != "1",
              let hours = text("time_duration_hours").flatMap(Int.init), (0...169).contains(hours),
              let minutes = text("time_duration_minutes").flatMap(Int.init), (0..<60).contains(minutes),
              let seconds = text("time_duration_seconds").flatMap(Int.init), (0..<60).contains(seconds) else { return nil }
        return hours * 3600 + minutes * 60 + seconds
    }

    var timestamp: Date? {
        guard let date = child("ptime_date")?.text("date"), date.count == 8, let day = Int(date),
              let time = child("ptime_time_duration")?.durationSeconds, time < 86400 else { return nil }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let components = DateComponents(year: day / 10000, month: day / 100 % 100, day: day % 100)
        return calendar.date(from: components)?.addingTimeInterval(TimeInterval(time))
    }
}
