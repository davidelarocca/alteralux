import XCTest

/// A photo being developed: the photo, the bar under it, the strip, and the inspector's three pages.
final class DevelopTests: AppTestCase {
    /// The copy, developing the RAW of a gray card, with the inspector open on its first page.
    private func developGrayCard(in language: Language = .english) async throws -> XCUIApplication {
        let app = try await launchApp(opening: [TestPhotos.grayCard()], in: language)
        TestApp.waitForElement(labelStartingWith: language.developedPhoto, in: app, timeout: 60)
        TestApp.control(language.adjustments, in: app).click()
        return app
    }

    func testBasicsAreAccessible() async throws {
        let app = try await developGrayCard()
        try AccessibilityAudit.check(app)
    }

    func testLabIsAccessible() async throws {
        let app = try await developGrayCard()
        TestApp.control(Language.english.lab, in: app).click()
        try AccessibilityAudit.check(app)
    }

    func testRecipesAreAccessible() async throws {
        let app = try await developGrayCard()
        TestApp.control(Language.english.recipes, in: app).click()
        try AccessibilityAudit.check(app)
    }

    /// Each page of the inspector, open beside the photo at the window's smallest size.
    func testEachPageFitsTheSmallestWindow() async throws {
        for language in Language.all {
            let app = try await developGrayCard(in: language)
            LayoutAudit.shrinkWindow(app)
            try LayoutAudit.check(app)
            TestApp.control(language.lab, in: app).click()
            try LayoutAudit.check(app)
            TestApp.control(language.recipes, in: app).click()
            try LayoutAudit.check(app)
        }
    }

    func testExportSheetIsAccessibleAndFits() async throws {
        let app = try await developGrayCard()
        LayoutAudit.shrinkWindow(app)
        app.typeKey("e", modifierFlags: .command)
        XCTAssertTrue(app.sheets.firstMatch.waitForExistence(timeout: 10), "Export… showed no sheet.")
        try AccessibilityAudit.check(app)
        try LayoutAudit.check(app)
    }

    /// Several photos handed over at once are all opened, in the strip: only the first was
    /// before 2026-11-19 (roadmap, step 1).
    func testSeveralPhotosOpenedAtOnceAreAllInTheStrip() async throws {
        let files = try (1 ... 3).map { try TestPhotos.picture($0) }
        let app = try await launchApp(opening: files)
        TestApp.waitForElement(labelStartingWith: Language.english.developedPhoto, in: app, timeout: 60)
        for file in files {
            let photo = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", file.lastPathComponent)).firstMatch
            XCTAssertTrue(photo.waitForExistence(timeout: 10), "\(file.lastPathComponent) is not in the strip.")
        }
    }

    /// With a photo on screen, the commands that act on it are on.
    func testCommandsActOnThePhoto() async throws {
        let app = try await developGrayCard()
        TestApp.expectMenuItems(["Export…"], inMenu: "File", enabled: true, of: app)
        TestApp.expectMenuItems(["Reset Adjustments", "Crop and Straighten", "Copy Adjustments"], inMenu: "Edit", enabled: true, of: app)
        TestApp.expectMenuItems(["Show Original", "Zoom to Fit", "Actual Size"], inMenu: "View", enabled: true, of: app)
    }
}
