import Foundation

/// The copy of the app the UI tests launch (ADR 0031).
///
/// The `AlteraluxUnderTest` target builds it from the app's own code with a bundle identifier of
/// its own, so the system gives it a container of its own: it never sees the user's library,
/// recipes, edits or preferences, and launching it never quits the user's app. It also keeps
/// nothing between launches, so every test starts from an empty library: its files live in a
/// temporary folder emptied at launch, and its preferences, window frames included, are cleared.
enum TestCopy {
    /// The copy's bundle identifier, set in `apple/project.yml`.
    static let bundleIdentifier = "io.github.davidelarocca.alteralux.uitests"
    /// The launch argument every UI test passes. Only the copy accepts it: the user's app
    /// launched with it quits before reading anything, so a test pointed at the wrong app
    /// cannot reach the user's photos.
    static let argument = "-AlteraluxUITests"

    /// What a launch is.
    enum Launch: Equatable {
        /// The user's app.
        case app
        /// The copy the UI tests launch.
        case testCopy
        /// The user's app, launched by a UI test: it quits at once.
        case refused
    }

    static func launch(bundleIdentifier: String?, arguments: [String]) -> Launch {
        if bundleIdentifier == Self.bundleIdentifier {
            return .testCopy
        }
        return arguments.contains(argument) ? .refused : .app
    }

    /// The launch of this process.
    static var current: Launch {
        launch(bundleIdentifier: Bundle.main.bundleIdentifier, arguments: ProcessInfo.processInfo.arguments)
    }

    /// The copy's model, on an empty slate: the folder of the previous launch removed, the
    /// preferences cleared. Called only in the copy, whose container is its own.
    @MainActor
    static func freshModel() -> AppModel {
        UserDefaults.standard.removePersistentDomain(forName: bundleIdentifier)
        let folder = URL.temporaryDirectory.appending(path: "ui-tests", directoryHint: .isDirectory)
        try? FileManager.default.removeItem(at: folder)
        return AppModel(
            editsDirectory: folder.appending(path: "edits", directoryHint: .isDirectory),
            lensesDirectory: Bundle.main.resourceURL?.appending(path: "lensfun/db"),
        )
    }

    /// Ends a launch of the user's app by a UI test, before anything is read.
    static func refuse() -> Never {
        let message = "alteralux: launched with \(argument), which only the copy of the app built for the UI tests "
            + "(\(bundleIdentifier)) accepts. Quitting before reading anything.\n"
        FileHandle.standardError.write(Data(message.utf8))
        exit(EXIT_FAILURE)
    }
}
