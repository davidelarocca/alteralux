import AlteraluxKit
import Foundation
import Testing
@testable import AlteraluxUI

/// Undo after the app quits and starts again (ADR 0028): each photo's steps come back with it.
@MainActor
struct UndoAcrossLaunchesTests {
    /// Test pictures in a folder of their own; each launch keeps what it remembers there.
    @MainActor
    private struct Fixture {
        let folder: URL
        let photos: [URL]

        init(count: Int = 1) throws {
            photos = try WindowedTests.writeTestPictures(count: count)
            folder = photos[0].deletingLastPathComponent()
        }

        /// A launch of the app, with an undo manager of its own, as a window gives it.
        func launch() -> AppModel {
            let model = AppModel(dataDirectory: WindowedTests.engineData, editsDirectory: folder.appendingPathComponent("edits"))
            let undoManager = UndoManager()
            // No run loop groups the steps here: each change opens and closes its own.
            undoManager.groupsByEvent = false
            model.history.undoManager = undoManager
            return model
        }

        func remove() {
            try? FileManager.default.removeItem(at: folder)
        }
    }

    /// Makes one change, as a control does, and waits for it to stand still and be kept.
    private func change(_ model: AppModel, exposure: Double) async {
        model.settings.exposureEV = exposure
        model.settingsDidChange()
        model.settleChange()
        await model.history.waitUntilSaved()
    }

    private func undo(_ model: AppModel) async {
        model.undo()
        await model.history.waitUntilSaved()
    }

    @Test func aPhotoOpenedAgainIsUndoneThroughItsEarlierSteps() async throws {
        let fixture = try Fixture()
        defer { fixture.remove() }
        let first = fixture.launch()
        first.open(fixture.photos)
        for exposure in [0.3, 0.6, 0.9] {
            await change(first, exposure: exposure)
        }

        // The app quits and starts again: the photo comes back as it was left, and Undo goes on.
        let next = fixture.launch()
        next.open(fixture.photos)
        #expect(next.settings.exposureEV == 0.9 && next.canUndo)
        await undo(next)
        #expect(next.settings.exposureEV == 0.6)
        await undo(next)
        await undo(next)
        #expect(next.settings.exposureEV == 0 && !next.canUndo)
        // Redo takes up the steps just undone.
        next.redo()
        await next.history.waitUntilSaved()
        #expect(next.settings.exposureEV == 0.3)

        // A third launch starts where the second stopped: one step to undo.
        let third = fixture.launch()
        third.open(fixture.photos)
        #expect(third.settings.exposureEV == 0.3 && third.canUndo)
        await undo(third)
        #expect(third.settings.exposureEV == 0 && !third.canUndo)
    }

    @Test func stepsOfAPhotoChangedAnotherWayAreNotUsed() async throws {
        let fixture = try Fixture()
        defer { fixture.remove() }
        let first = fixture.launch()
        first.open(fixture.photos)
        await change(first, exposure: 0.4)
        await change(first, exposure: 0.8)

        // Changed elsewhere (another Mac, a recipe from the library): the steps lead elsewhere.
        let elsewhere = EditStore(fallbackDirectory: fixture.folder.appendingPathComponent("edits"))
        try await elsewhere.save(DevelopSettings(exposureEV: -1), for: fixture.photos[0])

        let next = fixture.launch()
        next.open(fixture.photos)
        #expect(next.settings.exposureEV == -1)
        #expect(!next.canUndo)
    }

    @Test func aPhotoOnlyLookedAtTakesItsStepsAwayWhenAnotherIsShown() async throws {
        let fixture = try Fixture(count: 2)
        defer { fixture.remove() }
        let first = fixture.launch()
        first.open(fixture.photos)
        await change(first, exposure: 0.5)

        let next = fixture.launch()
        next.open(fixture.photos)
        #expect(next.selection?.url == fixture.photos[0] && next.canUndo)
        // Another photo on screen: Undo does not reach back into the one only looked at.
        next.select(next.photos[1])
        #expect(!next.canUndo)
        // Shown again, it has its steps again.
        next.select(next.photos[0])
        #expect(next.canUndo)
        await undo(next)
        #expect(next.settings.exposureEV == 0)

        // Undone, it was changed: its steps stay while another photo is shown.
        next.select(next.photos[1])
        #expect(next.canRedo)
    }
}
