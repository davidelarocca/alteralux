import XCTest

/// A test of the app's copy: it stops at the first failure, since what follows a missing window or
/// photo would only fail for the same reason.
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
