import Foundation
import AlarmKit
import BackgroundTasks
import Observation

@MainActor @Observable final class Reminders {
    static let taskID = "family.shabbostimer.refresh"
    static let site = URL(string: "https://www.chabad.org/calendar/candlelighting_cdo/locationId/60035/locationType/2/jewish/Candle-Lighting.htm")!
    let cache: WeekCache
    var weeks = [Week]()
    var confirmed = [UUID: Date]()
    var stale = false
    var busy = false
    var refreshFailed = false
    var nextRefresh: Date?
    var enabled = false
    var message: String?
    private let live: Bool

    init(cache: WeekCache, live: Bool = false) {
        self.cache = cache
        self.live = live
        if live {
            enabled = UserDefaults.standard.object(forKey: "enabled") as? Bool ?? true
            weeks = (try? cache.read(now: .now)) ?? []
        }
    }

    func refresh(now: Date = .now, page: String? = nil, foreground: Bool = false) async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        if live && enabled && foreground {
            message = nil
            if AlarmManager.shared.authorizationState == .notDetermined {
                _ = try? await AlarmManager.shared.requestAuthorization()
            }
            if AlarmManager.shared.authorizationState != .authorized {
                message = "Allow alarms for Shabbos Timer in Settings."
            }
        }
        do {
            let input: String
            if let page { input = page }
            else {
                let request = URLRequest(url: Self.site, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
                let (data, response) = try await URLSession.shared.data(for: request)
                guard (response as? HTTPURLResponse)?.statusCode == 200, response.url?.host == Self.site.host,
                      data.count < 2_000_000 else { throw URLError(.badServerResponse) }
                input = String(decoding: data, as: UTF8.self)
            }
            let parsed = try await Task.detached { try Source.parse(input) }.value
            try cache.merge(parsed, now: now)
            stale = false
        } catch {
            stale = true
        }
        weeks = (try? cache.read(now: now)) ?? []
        guard live else { return }
        if enabled && AlarmManager.shared.authorizationState == .authorized {
            confirmed = await SystemAlarm.store.sync(weeks, now: Date())
        } else { confirmed = [:] }
        let missing = weeks.contains { week in
            week.times.enumerated().contains { i, date in date > now && confirmed[week.id(for: i)] != date }
        }
        let request = BGAppRefreshTaskRequest(identifier: Self.taskID)
        let next = Week.refresh(weeks, now: now)
        let urgent = (stale && weeks.count != 1) || (enabled && missing)
        nextRefresh = urgent ? min(next, now.addingTimeInterval(3600)) : next
        request.earliestBeginDate = nextRefresh
        do {
            try BGTaskScheduler.shared.submit(request)
            refreshFailed = false
        } catch { refreshFailed = true }
        #if DEBUG
        let report = ["authorized: \(AlarmManager.shared.authorizationState)",
                      "enabled: \(enabled), stale: \(stale), refreshFailed: \(refreshFailed)",
                      "refresh requested: \(String(describing: nextRefresh))",
                      "confirmed: \(confirmed.values.sorted())"].joined(separator: "\n")
        try? report.write(to: URL.documentsDirectory.appendingPathComponent("alarm-check.txt"),
                          atomically: true, encoding: .utf8)
        #endif
    }

    func coveredThrough(now: Date) -> Date? {
        var last: Date?
        for week in weeks {
            for (i, date) in week.times.enumerated() where date > now {
                guard confirmed[week.id(for: i)] == date else { return last }
                last = date
            }
        }
        return last
    }

    func toggle() async {
        guard live, !busy else { return }
        message = nil
        do {
            if enabled {
                let after = SystemAlarm.store.disable()
                confirmed = after ?? [:]
                guard after?.isEmpty == true else {
                    message = "Couldn’t confirm all alarms are off. Check Settings."
                    return
                }
                enabled = false
            } else {
                guard try await AlarmManager.shared.requestAuthorization() == .authorized else {
                    message = "Allow alarms for Shabbos Timer in Settings."
                    return
                }
                enabled = true
            }
            UserDefaults.standard.set(enabled, forKey: "enabled")
            await refresh()
        } catch {
            message = "Couldn’t change alarms. Check Settings and try again."
        }
    }
}
