import XCTest
import AlarmKit
@testable import ShabbosTimer

final class SystemAlarmTests: XCTestCase {
    func testFixedInstant() {
        let date = Date(timeIntervalSince1970: 1800000000)
        XCTAssertEqual(SystemAlarm.fixedDate(.fixed(date)), date)
        XCTAssertNil(SystemAlarm.fixedDate(nil))
    }
}
