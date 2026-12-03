import XCTest

/// Phase 0 smoke test: the app launches and shows the root screen.
final class LaunchUITests: XCTestCase {
    @MainActor
    func testLaunchShowsTasksScreen() {
        let app = XCUIApplication()
        app.launchArguments += ["-ui-testing", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        XCTAssertTrue(app.navigationBars["Tasks"].waitForExistence(timeout: 10))
    }
}
