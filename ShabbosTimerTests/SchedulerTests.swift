import XCTest
@testable import ShabbosTimer

final class SchedulerTests: XCTestCase {
    @MainActor func testTwoWeeksAndRetry() async throws {
        let weeks = try Source.parse(CalendarTests.page)
        let now = weeks[0].candles.addingTimeInterval(-3600)
        var pending = [UUID: Date]()
        var calls = 0
        let store = AlarmStore(read: { pending }, cancel: { pending[$0] = nil }, add: { id, date in
            calls += 1
            if calls == 2 { throw URLError(.resourceUnavailable) }
            pending[id] = date
        })
        _ = await store.sync(weeks, now: now)
        XCTAssertEqual(pending.count, 1)
        let result = await store.sync(weeks, now: now)
        XCTAssertEqual(result.values.sorted(), weeks.flatMap(\.times))
        _ = await store.sync(weeks, now: now)
        XCTAssertEqual(calls, 5)
        let changed = Week(candles: weeks[0].candles, shabbatEnd: weeks[0].shabbatEnd,
                           finalEnd: weeks[0].finalEnd.addingTimeInterval(600))
        _ = await store.sync([changed, weeks[1]], now: weeks[0].candles)
        XCTAssertFalse(pending.values.contains(weeks[0].times[1]))
        XCTAssertTrue(pending.values.contains(changed.times[1]))
        XCTAssertEqual(calls, 6)
    }
}

extension SchedulerTests {
    @MainActor func testRefreshKeepsDatesOnChallenge() async throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let model = Reminders(cache: WeekCache(url: url))
        let now = Date(timeIntervalSince1970: 1797206400)
        await model.refresh(now: now, page: CalendarTests.page)
        XCTAssertEqual(model.weeks.count, 2)
        XCTAssertFalse(model.stale)
        await model.refresh(now: now, page: "Just a moment...")
        XCTAssertTrue(model.stale)
        XCTAssertEqual(model.weeks.count, 2)
        XCTAssertTrue(model.confirmed.isEmpty)
    }
}

extension SchedulerTests {
    @MainActor func testFailureDoesNotRemoveUnrelatedAlarm() async throws {
        let week = try XCTUnwrap(Source.parse(CalendarTests.page).first)
        let id = week.id(for: 1)
        var pending = [week.id(for: 0): week.times[0].addingTimeInterval(60),
                       id: week.times[1].addingTimeInterval(60)]
        let store = AlarmStore(read: { pending }, cancel: { pending[$0] = nil },
                               add: { _,_ in throw CancellationError() })
        _ = await store.sync([week], now: week.candles.addingTimeInterval(-3600))
        XCTAssertNotNil(pending[id])
    }
}

extension SchedulerTests {
    @MainActor func testFailedDisableReadsBackRemainingIDs() {
        let one = UUID(), two = UUID()
        var saved = [one: Date(), two: Date()]
        let store = AlarmStore(read: { saved }, cancel: { id in
            if saved.count == 1 { throw CancellationError() }
            saved[id] = nil
        }, add: { _,_ in })
        XCTAssertEqual(store.disable()?.count, 1)
    }
}

extension SchedulerTests {
    @MainActor func testAutoSetupUnlessDeliberatelyDisabled() {
        let settings = UserDefaults.standard
        let saved = settings.object(forKey: "enabled")
        defer { settings.set(saved, forKey: "enabled") }
        settings.removeObject(forKey: "enabled")
        let cache = WeekCache(url: URL.documentsDirectory.appendingPathComponent("test.json"))
        XCTAssertTrue(Reminders(cache: cache, live: true).enabled)
        settings.set(false, forKey: "enabled")
        XCTAssertFalse(Reminders(cache: cache, live: true).enabled)
    }
}
