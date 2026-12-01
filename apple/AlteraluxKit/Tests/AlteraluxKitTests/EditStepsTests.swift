import Foundation
import Testing
@testable import AlteraluxKit

/// The steps of undo of a photo, kept between launches (ADR 0028).
struct EditStepsTests {
    private func settings(_ exposure: Double) -> DevelopSettings {
        DevelopSettings(exposureEV: exposure)
    }

    @Test func atMostTheLastFiftyStepsAreKeptAndARepeatIsNotAStep() {
        var steps = EditSteps(present: settings(0))
        for index in 0 ..< 60 {
            steps.push(settings(Double(index) / 10))
        }
        #expect(steps.past.count == EditSteps.limit)
        #expect(steps.past.first == settings(1) && steps.past.last == settings(5.9))
        steps.push(settings(5.9))
        #expect(steps.past.count == EditSteps.limit)
        #expect(steps.pop() == settings(5.9) && steps.past.last == settings(5.8))
    }

    @Test func aLastStepBackToWhereTheStepsLeadIsNotKept() {
        var steps = EditSteps(past: [settings(0), settings(1)], present: settings(1))
        #expect(steps.kept.past == [settings(0)])
        steps.present = settings(2)
        #expect(steps.kept.past == [settings(0), settings(1)])
    }

    @Test func theStepsOfAPhotoAreReadBackAndForgotten() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("alteralux-steps-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = EditStepsStore(directory: folder)
        let photo = folder.appendingPathComponent("photo.dng")
        #expect(store.load(for: photo) == nil)

        let steps = EditSteps(past: [settings(0), settings(0.5)], present: settings(1))
        try await store.save(steps, for: photo)
        #expect(store.load(for: photo) == steps)
        #expect(store.load(for: folder.appendingPathComponent("other.dng")) == nil)

        // Steps that take nothing back leave nothing behind.
        try await store.save(EditSteps(present: settings(1)), for: photo)
        #expect(store.load(for: photo) == nil)
    }
}
