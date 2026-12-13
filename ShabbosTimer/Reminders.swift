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
    var enabled = false
    var message: String?
    private let live: Bool

    init(cache: WeekCache, live: Bool = false) {
        self.cache = cache
        self.live = live
        if live {
            enabled = UserDefaults.standard.bool(forKey: "enabled")
            weeks = (try? cache.read(now: .now)) ?? []
        }
    }

    func refresh(now: Date = .now, page: String? = nil) async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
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
        if enabled {
            confirmed = await SystemAlarm.store.sync(weeks, now: Date())
        }
        let missing = weeks.contains { week in
            week.times.enumerated().contains { i, date in date > now && confirmed[week.id(for: i)] != date }
        }
        let request = BGAppRefreshTaskRequest(identifier: Self.taskID)
        let next = Week.refresh(weeks, now: now)
        request.earliestBeginDate = stale || (enabled && missing) ? min(next, now.addingTimeInterval(3600)) : next
        do {
            try BGTaskScheduler.shared.submit(request)
            refreshFailed = false
        } catch { refreshFailed = true }
    }

    func toggle() async {
        guard live, !busy else { return }
        message = nil
        do {
            if enabled {
                for id in try SystemAlarm.store.read().keys {
                    try SystemAlarm.store.cancel(id)
                }
                confirmed = try SystemAlarm.store.read()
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
