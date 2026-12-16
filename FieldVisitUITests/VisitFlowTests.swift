import XCTest

final class VisitFlowTests: XCTestCase {
    @MainActor
    func testLogRelaunchAndRetry() {
        continueAfterFailure = false
        let app = XCUIApplication()
        let shop = "Market " + UUID().uuidString.prefix(6)
        app.launchEnvironment["VISIT_TEST_RUN"] = UUID().uuidString
        app.launch()
        app.buttons["Log visit"].tap()
        app.textFields["Shop name"].tap()
        app.textFields["Shop name"].typeText(shop)
        app.descendants(matching: .any)["Successful"].firstMatch.tap()
        app.buttons["Save"].tap()
        XCTAssertTrue(app.descendants(matching: .any)[shop].waitForExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any)["Failed"].firstMatch.waitForExistence(timeout: 5))
        app.terminate()
        app.launch()
        XCTAssertTrue(app.descendants(matching: .any)[shop].waitForExistence(timeout: 5))
        let retry = app.buttons["Retry"].firstMatch
        XCTAssertTrue(retry.waitForExistence(timeout: 5))
        app.descendants(matching: .any)["Sync options"].firstMatch.tap()
        app.descendants(matching: .any)["Simulate sync failure"].tap()
        retry.tap()
        XCTAssertTrue(app.descendants(matching: .any)["Synced"].firstMatch.waitForExistence(timeout: 5))
    }
}
