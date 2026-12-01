import XCTest

/// The Recipes window, opened from the Window menu. The copy starts with no recipes.
final class RecipesWindowTests: AppTestCase {
    /// The copy with the Recipes window in front and the main window closed, so that the window
    /// the layout audit shrinks is the Recipes window.
    private func showRecipes() -> XCUIApplication {
        let app = launchApp()
        TestApp.waitForElement(labelStartingWith: Language.english.openAPhoto, in: app)
        TestApp.chooseMenuItem("Recipes", inMenu: "Window", of: app)
        TestApp.waitForElement(labelStartingWith: Language.english.noRecipes, in: app)
        app.windows["alteralux"].buttons[XCUIIdentifierCloseWindow].click()
        XCTAssertTrue(app.windows["alteralux"].waitForNonExistence(timeout: 10), "The main window stayed open.")
        return app
    }

    func testIsAccessible() throws {
        let app = showRecipes()
        try AccessibilityAudit.check(app)
    }

    func testFitsTheSmallestWindow() throws {
        let app = showRecipes()
        LayoutAudit.shrinkWindow(app)
        try LayoutAudit.check(app)
    }
}
