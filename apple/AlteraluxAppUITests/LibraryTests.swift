import XCTest

/// The library, with a folder of test pictures added to it from the Finder.
final class LibraryTests: AppTestCase {
    /// The copy, showing the folder of the three test pictures.
    private func showFolder(in language: Language = .english) async throws -> XCUIApplication {
        let app = try await launchApp(opening: [TestPhotos.folder()], in: language)
        TestApp.waitForElement(labelStartingWith: "Picture 1.jpg", in: app)
        return app
    }

    func testIsAccessible() async throws {
        let app = try await showFolder()
        try AccessibilityAudit.check(app)
    }

    func testFitsTheSmallestWindow() async throws {
        for language in Language.all {
            let app = try await showFolder(in: language)
            LayoutAudit.shrinkWindow(app)
            try LayoutAudit.check(app)
        }
    }

    /// A photo selected brings the bar of actions over the grid: it fits the smallest window too.
    func testWithASelectionFitsTheSmallestWindow() async throws {
        for language in Language.all {
            let app = try await showFolder(in: language)
            LayoutAudit.shrinkWindow(app)
            TestApp.waitForElement(labelStartingWith: "Picture 1.jpg", in: app).click()
            try AccessibilityAudit.check(app)
            try LayoutAudit.check(app)
        }
    }
}
