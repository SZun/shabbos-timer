import XCTest
@testable import ShabbosTimer

final class CalendarTests: XCTestCase {
    static let page = """
    <h2>Highland Park, IL 60035</h2>
    Friday, December 18, 2026 Tevet 8, 5787 <b>Light Candles at 4:01 PM</b>
    Saturday, December 19, 2026 Tevet 9, 5787 Shabbat Ends 5:08 PM
    Friday, December 25, 2026 Light Candles at 4:05 PM
    Saturday, December 26, 2026 Shabbat Ends 5:12 PM
    """
    func testTwoWeeks() throws {
        let weeks = try Source.parse(Self.page)
        XCTAssertEqual(weeks.count, 2)
        XCTAssertEqual(weeks.flatMap(\.times).map { ISO8601DateFormatter().string(from: $0) },
                       ["2026-12-18T21:51:00Z", "2026-12-19T23:09:00Z",
                        "2026-12-25T21:55:00Z", "2026-12-26T23:13:00Z"])
    }
}

extension CalendarTests {
    func testHolidayChain() throws {
        let april = """
        Highland Park, IL 60035
        Friday, April 11, 2025 Light Candles at 7:00 PM
        Saturday, April 12, 2025 Light Holiday Candles after 8:02 PM
        Sunday, April 13, 2025 Light Holiday Candles after 8:04 PM
        Monday, April 14, 2025 Holiday Ends 8:05 PM
        """
        let week = try XCTUnwrap(Source.parse(april).first)
        XCTAssertEqual(ISO8601DateFormatter().string(from: week.times[1]), "2025-04-15T01:06:00Z")
        XCTAssertThrowsError(try Source.parse(String(april.split(separator: "Monday").first!)))
    }
    func testChallengeAndWrongLocation() {
        XCTAssertThrowsError(try Source.parse("Just a moment..."))
        XCTAssertThrowsError(try Source.parse(Self.page.replacingOccurrences(of: "60035", with: "60036")))
    }
}

extension CalendarTests {
    func testRollAfterEndingPlaybackAndRetainOffline() throws {
        let weeks = try Source.parse(Self.page)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let clock = weeks[0].candles.addingTimeInterval(-3600)
        let cache = WeekCache(url: url)
        try cache.merge(weeks, now: clock)
        XCTAssertThrowsError(try cache.merge([], now: clock))
        let current = try cache.read(now: clock)
        XCTAssertEqual(current, weeks)
        let start = weeks[0].times[1]
        XCTAssertEqual(Week.refresh(current, now: clock), start.addingTimeInterval(30))
        XCTAssertEqual(try cache.read(now: start).count, 2)
        XCTAssertEqual(try cache.read(now: start.addingTimeInterval(30)), [weeks[1]])
    }
}

extension CalendarTests {
    func testMissingFridayCannotBeCalledNextWeek() throws {
        let data = Self.page.replacingOccurrences(of: "December 25, 2026", with: "January 1, 2027")
            .replacingOccurrences(of: "December 26, 2026", with: "January 2, 2027")
        let weeks = try Source.parse(data)
        let now = weeks[0].candles.addingTimeInterval(-86400)
        let cache = WeekCache(url: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
        try cache.merge(weeks, now: now)
        XCTAssertEqual(try cache.read(now: now), [weeks[0]])
        XCTAssertThrowsError(try cache.merge([weeks[1]], now: now))
        XCTAssertEqual(try cache.read(now: now), [weeks[0]])
    }
}

extension CalendarTests {
    func testRetrySundayMorningWhenPageHasOnlyNextWeekend() throws {
        let weeks = try Source.parse(Self.page)
        let saturday = weeks[0].completeAt
        let sunday = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-12-20T14:00:00Z"))
        XCTAssertEqual(Week.refresh([weeks[1]], now: saturday), sunday)
        XCTAssertEqual(Week.refresh([], now: saturday), sunday)
        XCTAssertGreaterThan(Week.refresh([weeks[1]], now: sunday), sunday)
    }
}

extension CalendarTests {
    func testEmptySaturdayMorningCacheRetriesBeforeEvening() throws {
        let morning = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-12-19T15:00:00Z"))
        let model = Week.refresh([], now: morning)
        XCTAssertLessThanOrEqual(model, morning.addingTimeInterval(6 * 3600))
    }
}
