import XCTest

extension XCUIApplication {
    /// Launches the app with a fresh in-memory store (`-ui-testing`), in English
    /// with a QWERTY keyboard.
    /// - Parameters:
    ///   - sampleData: start with the three sample tasks.
    ///   - testingFiles: export and import use a file in the app's temporary
    ///     directory instead of the system file pickers, which XCUITest cannot drive.
    static func launchForTesting(sampleData: Bool = false, testingFiles: Bool = false) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-ui-testing",
            // Use an English QWERTY keyboard whatever the simulator's settings:
            // other keyboards (e.g. Japanese kana) drop or convert typed text.
            "-AppleLanguages", "(en)",
            "-AppleLocale", "en_US",
            "-AppleKeyboards", "(en_US@sw=QWERTY;hw=Automatic)",
        ]
        if sampleData {
            app.launchArguments.append("-ui-testing-sample-data")
        }
        if testingFiles {
            app.launchArguments.append("-ui-testing-files")
        }
        app.launch()
        return app
    }

    /// Focuses `element`, optionally deletes its text, and types `text`.
    func enter(_ text: String, into element: XCUIElement, replacing: Bool = false) {
        XCTAssertTrue(element.waitForExistence(timeout: 5))
        // Tap at the end of the first line: a tap in the empty area of a
        // multi-line field does not focus it, and the cursor must land after
        // the existing text for the deletes below to clear it.
        element.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.1)).tap()
        dismissKeyboardTip()
        if replacing, let current = element.value as? String, !current.isEmpty,
            current != element.placeholderValue
        {
            element.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: current.count))
        }
        if !text.isEmpty {
            element.typeText(text)
        }
    }

    /// A fresh simulator shows a "slide to type" tip over the keyboard on first
    /// use, which swallows keystrokes until it is dismissed.
    func dismissKeyboardTip() {
        let continueButton = keyboards.buttons["Continue"]
        if continueButton.waitForExistence(timeout: 1) {
            continueButton.tap()
        } else if buttons["Continue"].exists {
            buttons["Continue"].tap()
        }
    }

    /// The multi-line description field (a text view or text field depending on the iOS version).
    var descriptionField: XCUIElement {
        let textView = textViews["task_description"]
        return textView.waitForExistence(timeout: 2) ? textView : textFields["task_description"]
    }

    /// Goes back from the details screen to the list.
    func goBack() {
        navigationBars.buttons.element(boundBy: 0).tap()
    }
}
