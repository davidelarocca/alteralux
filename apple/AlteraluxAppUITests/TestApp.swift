import AppKit
import XCTest

/// The copy of alteralux the UI tests drive (`AlteraluxUnderTest`, ADR 0031), and the photos they
/// hand it.
///
/// The copy has a bundle identifier of its own: it never opens the user's library and never quits
/// their app, and it starts from an empty library at each launch. Every test starts it through
/// `launchApp()`, whose argument the user's app refuses (`TestCopy` in AlteraluxUI).
@MainActor
enum TestApp {
    /// Accepted only by the copy: the user's app launched with it quits before reading anything.
    static let isolation = ["-AlteraluxUITests", "YES"]

    /// The copy's bundle, beside the test runner in the build products.
    static var url: URL {
        // .../Products/Debug/AlteraluxAppUITests-Runner.app/Contents/PlugIns/AlteraluxAppUITests.xctest
        Bundle(for: BundleMarker.self).bundleURL
            .deletingLastPathComponent() // PlugIns
            .deletingLastPathComponent() // Contents
            .deletingLastPathComponent() // AlteraluxAppUITests-Runner.app
            .deletingLastPathComponent() // Debug
            .appending(path: "AlteraluxUnderTest.app")
    }

    /// Launches the copy in `language`, with no window restored from an earlier launch, and waits
    /// for its window.
    static func launchApp(in language: Language = .english) -> XCUIApplication {
        let app = XCUIApplication(url: url)
        app.launchArguments = isolation + [
            "-AppleLanguages", "(\(language.code))",
            "-AppleLocale", language.locale,
            "-ApplePersistenceIgnoreState", "YES",
        ]
        app.launch()
        XCTAssertTrue(app.windows.firstMatch.waitForExistence(timeout: 30), "The app showed no window.")
        return app
    }

    /// Hands files or folders to the running copy as the Finder does: the system gives it access
    /// to them.
    static func open(_ urls: [URL]) async throws {
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true
        _ = try await NSWorkspace.shared.open(urls, withApplicationAt: url, configuration: configuration)
    }

    /// The first control named `name` (its title, label or identifier): a button, a toggle, a
    /// segment, a menu button or a pop-up button.
    static func control(_ name: String, in app: XCUIApplication) -> XCUIElement {
        // Queries take predicates on attributes, not blocks: they are evaluated in the app.
        let types: [XCUIElement.ElementType] = [.button, .checkBox, .radioButton, .toggle, .menuButton, .popUpButton]
        let predicate = NSPredicate(
            format: "elementType IN %@ AND (label == %@ OR title == %@ OR identifier == %@)",
            types.map(\.rawValue), name, name, name,
        )
        return app.descendants(matching: .any).matching(predicate).firstMatch
    }

    /// Clicks the item `item` of the menu `menu` in the menu bar.
    static func chooseMenuItem(_ item: String, inMenu menu: String, of app: XCUIApplication) {
        let bar = app.menuBars.menuBarItems[menu]
        XCTAssertTrue(bar.waitForExistence(timeout: 10), "No \(menu) menu.")
        bar.click()
        let entry = bar.menuItems[item]
        XCTAssertTrue(entry.waitForExistence(timeout: 10), "No \(item) in the \(menu) menu.")
        entry.click()
    }

    /// Fails for each item of the menu `menu` in `items` that is not on (`enabled`) or off.
    static func expectMenuItems(
        _ items: [String], inMenu menu: String, enabled: Bool, of app: XCUIApplication,
        file: StaticString = #filePath, line: UInt = #line,
    ) {
        let bar = app.menuBars.menuBarItems[menu]
        XCTAssertTrue(bar.waitForExistence(timeout: 10), "No \(menu) menu.", file: file, line: line)
        bar.click()
        for item in items {
            let entry = bar.menuItems[item]
            XCTAssertTrue(entry.waitForExistence(timeout: 5), "No \(item) in the \(menu) menu.", file: file, line: line)
            XCTAssertEqual(entry.isEnabled, enabled, "\(menu) > \(item) is \(entry.isEnabled ? "on" : "off").", file: file, line: line)
        }
        app.typeKey(.escape, modifierFlags: [])
    }

    /// Waits until an element whose label starts with `prefix` is on screen, or a text that
    /// starts with it: on macOS a text keeps its words in its value, and its label is empty.
    @discardableResult
    static func waitForElement(labelStartingWith prefix: String, in app: XCUIApplication, timeout: TimeInterval = 30) -> XCUIElement {
        let labelled = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).firstMatch
        let text = app.staticTexts.matching(NSPredicate(format: "value BEGINSWITH %@", prefix)).firstMatch
        let deadline = Date.now.addingTimeInterval(timeout)
        repeat {
            if labelled.waitForExistence(timeout: 0.5) {
                return labelled
            }
            if text.exists {
                return text
            }
        } while Date.now < deadline
        XCTFail("Nothing named \(prefix)… appeared.")
        return labelled
    }
}

/// A class of this bundle, to find the bundle.
private final class BundleMarker {}

/// The test photos, in this bundle's resources: gradients drawn for the tests (`Test Pictures`:
/// `Picture 1.jpg` wide, `Picture 2.jpg` upright, `Picture 3.jpg` square) and the RAW of a gray card.
/// Handed to the copy from the build products: files the sandboxed test runner wrote would sit in its
/// container, which the copy should not have to read.
enum TestPhotos {
    /// The folder of the three pictures.
    static func folder() throws -> URL {
        try XCTUnwrap(Bundle(for: BundleMarker.self).url(forResource: "Test Pictures", withExtension: nil))
    }

    /// The picture `number`, 1 to 3.
    static func picture(_ number: Int) throws -> URL {
        try folder().appending(path: "Picture \(number).jpg")
    }

    /// The RAW of a gray card.
    static func grayCard() throws -> URL {
        try XCTUnwrap(Bundle(for: BundleMarker.self).url(forResource: "gray-card", withExtension: "dng"))
    }
}
