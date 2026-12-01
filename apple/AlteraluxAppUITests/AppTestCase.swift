import XCTest

/// A test of the app's copy: it stops at the first failure while it gets to a screen, since what
/// follows a missing window or photo would only fail for the same reason, and reports every issue
/// of the audits once there.
@MainActor
class AppTestCase: XCTestCase {
    /// Launches the copy in `language` (`TestApp.launchApp(in:)`).
    func launchApp(in language: Language = .english) -> XCUIApplication {
        continueAfterFailure = false
        return TestApp.launchApp(in: language)
    }

    /// Launches the copy and opens `files` in it, as the Finder does.
    func launchApp(opening files: [URL], in language: Language = .english) async throws -> XCUIApplication {
        let app = launchApp(in: language)
        try await TestApp.open(files)
        return app
    }

    /// `AccessibilityAudit.check` for every issue on screen, then, when there were any, one failure
    /// that names their elements: the check's own messages name only the kind of issue.
    func auditAccessibility(
        _ app: XCUIApplication, exceptions: [AccessibilityAudit.Exception] = [],
        file: StaticString = #filePath, line: UInt = #line,
    ) throws {
        continueAfterFailure = true
        let failures = testRun?.totalFailureCount ?? 0
        try AccessibilityAudit.check(app, exceptions: exceptions, file: file, line: line)
        guard (testRun?.totalFailureCount ?? 0) > failures else { return }
        let issues = try AccessibilityAudit.issues(app).map { issue in
            let element = issue.element
            return "\(issue.compactDescription): type \(element?.elementType.rawValue ?? 0), "
                + "label '\(element?.label ?? "")', identifier '\(element?.identifier ?? "")', "
                + "value '\(element?.value.map { "\($0)" } ?? "")', frame \(element?.frame ?? .zero)"
        }
        XCTFail("The audit's issues, chrome included: \(issues.joined(separator: " ¶ "))", file: file, line: line)
    }

    /// `LayoutAudit.check`, reporting every fault on screen.
    func auditLayout(_ app: XCUIApplication, exceptions: [LayoutAudit.Exception] = [], file: StaticString = #filePath, line: UInt = #line) throws {
        continueAfterFailure = true
        try LayoutAudit.check(app, exceptions: exceptions, file: file, line: line)
    }
}

/// The words the tests look for, in the languages the layout is checked in: English, and Italian,
/// whose titles are longer.
struct Language {
    let code: String
    let locale: String
    let openAPhoto: String
    let developedPhoto: String
    let adjustments: String
    let lab: String
    let recipes: String
    let noRecipes: String

    static let english = Language(
        code: "en", locale: "en_US", openAPhoto: "Open a Photo", developedPhoto: "Developed photo",
        adjustments: "Adjustments", lab: "Lab", recipes: "Recipes", noRecipes: "No Recipes",
    )
    static let italian = Language(
        code: "it", locale: "it_IT", openAPhoto: "Apri una foto", developedPhoto: "Foto sviluppata",
        adjustments: "Regolazioni", lab: "Laboratorio", recipes: "Ricette", noRecipes: "Nessuna ricetta",
    )
    static let all = [english, italian]
}
