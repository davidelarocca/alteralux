import Foundation
import Testing
@testable import AlteraluxUI

/// Which launch is the copy of the app the UI tests use, and which is refused (ADR 0031).
struct TestCopyTests {
    private let usersApp = "io.github.davidelarocca.alteralux"

    @Test func theUsersAppLaunchedByTheUserIsTheApp() {
        let launch = TestCopy.launch(bundleIdentifier: usersApp, arguments: ["/Applications/Alteralux.app/Contents/MacOS/Alteralux"])
        #expect(launch == .app)
    }

    @Test func theUsersAppLaunchedByAUITestQuits() {
        let launch = TestCopy.launch(bundleIdentifier: usersApp, arguments: ["Alteralux", TestCopy.argument, "YES"])
        #expect(launch == .refused)
    }

    @Test func theCopyIsTheCopyWithOrWithoutTheArgument() {
        #expect(TestCopy.launch(bundleIdentifier: TestCopy.bundleIdentifier, arguments: ["AlteraluxUnderTest", TestCopy.argument, "YES"]) == .testCopy)
        #expect(TestCopy.launch(bundleIdentifier: TestCopy.bundleIdentifier, arguments: ["AlteraluxUnderTest"]) == .testCopy)
    }

    @Test func anIdentifierThatOnlyStartsLikeTheCopysIsNotTheCopy() {
        let launch = TestCopy.launch(bundleIdentifier: TestCopy.bundleIdentifier + ".other", arguments: [TestCopy.argument])
        #expect(launch == .refused)
    }

    /// The identifier the copy checks is the one the project gives the copy's target.
    @Test func theProjectBuildsTheCopyWithItsIdentifier() throws {
        let project = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent() // TestCopyTests.swift
            .deletingLastPathComponent() // AlteraluxUITests
            .deletingLastPathComponent() // Tests
            .deletingLastPathComponent() // AlteraluxKit
            .appending(path: "project.yml")
        let spec = try String(contentsOf: project, encoding: .utf8)
        let copy = try #require(spec.range(of: "\n  AlteraluxUnderTest:\n"))
        // The target's lines, up to the blank line after them.
        let target = spec[copy.upperBound...].components(separatedBy: "\n\n").first ?? ""
        #expect(target.contains("PRODUCT_BUNDLE_IDENTIFIER: \(TestCopy.bundleIdentifier)\n"))
    }
}
