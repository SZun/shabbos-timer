import XCTest

final class OverviewTests: XCTestCase {
    @MainActor func testOverview() {
        let app = XCUIApplication()
        app.launchArguments = ["-demo"]
        app.launch()
        XCTAssertTrue(app.staticTexts["Highland Park, Illinois"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.staticTexts["Monday, April 14"].exists)
        XCTAssertTrue(app.staticTexts["Needs attention"].exists)
        XCTAssertTrue(app.staticTexts["Next week"].exists)
        XCTAssertTrue(app.staticTexts["Next reminder"].exists)
        XCTAssertTrue(app.staticTexts["Scheduled through Friday, April 11"].exists)
        XCTAssertTrue(app.buttons["Test Sound"].exists)
    }
}
