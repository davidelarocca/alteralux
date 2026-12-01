import XCTest

/// Where Tab takes the keyboard focus, with Keyboard navigation on (CI turns it on; a Mac where it
/// is off skips these tests).
///
/// First version: it measures and reports the order, which the expected orders will be written
/// from.
final class TabOrderTests: AppTestCase {
    private func measure(_ app: XCUIApplication, presses: Int = 30) throws -> String {
        guard FocusOrder.keyboardNavigationEnabled else {
            throw XCTSkip("Keyboard navigation is off: the focus order was not measured.")
        }
        var visited: [String] = []
        for _ in 0 ..< presses {
            app.typeKey(.tab, modifierFlags: [])
            visited.append(FocusOrder.focused(app) ?? "nothing")
        }
        return visited.joined(separator: " → ")
    }

    func testTheWindowWithNothingOpen() throws {
        let app = launchApp()
        TestApp.waitForElement(labelStartingWith: Language.english.openAPhoto, in: app)
        try XCTFail("Measured Tab order, nothing open: \(measure(app, presses: 12))")
    }

    func testAPhotoWithItsAdjustments() async throws {
        let app = try await launchApp(opening: [TestPhotos.grayCard()])
        TestApp.waitForElement(labelStartingWith: Language.english.developedPhoto, in: app, timeout: 60)
        TestApp.control(Language.english.adjustments, in: app).click()
        try XCTFail("Measured Tab order, developing with the adjustments: \(measure(app, presses: 40))")
    }
}
