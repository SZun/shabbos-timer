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
