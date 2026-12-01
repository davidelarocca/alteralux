import CryptoKit
import Foundation

/// The steps of undo of one photo's adjustments, as they are kept between launches (ADR 0028):
/// the adjustments before each step, and the adjustments the steps lead to.
///
/// They are the photo's own history, not the window's: what was done to the library
/// (discarding, moving, a recipe given to a selection) is not among them. They belong to the
/// photo only while its kept adjustments are `present`: changed another way (a recipe from the
/// library, another Mac), the steps lead somewhere else and are no longer used.
public struct EditSteps: Codable, Equatable, Sendable {
    /// How many steps are kept for a photo; the oldest go first.
    public static let limit = 50

    /// The adjustments before each step, the oldest first: Undo goes back to the last.
    public private(set) var past: [DevelopSettings]
    /// The adjustments the steps lead to.
    public var present: DevelopSettings

    public init(past: [DevelopSettings] = [], present: DevelopSettings) {
        self.past = Array(past.suffix(Self.limit))
        self.present = present
    }

    /// Adds a step that starts from `previous`. A step from where the last one started, or
    /// from where the steps lead, takes nothing back and is not added.
    public mutating func push(_ previous: DevelopSettings) {
        guard previous != past.last else { return }
        past.append(previous)
        if past.count > Self.limit {
            past.removeFirst(past.count - Self.limit)
        }
    }

    /// Takes the last step away, for Undo: the adjustments it goes back to.
    @discardableResult
    public mutating func pop() -> DevelopSettings? {
        past.popLast()
    }

    /// These steps as they are kept: without a last step that would go back to `present`
    /// itself, which Undo would show as nothing happening.
    public var kept: EditSteps {
        var steps = self
        while steps.past.last == steps.present {
            steps.past.removeLast()
        }
        return steps
    }
}

/// Where the steps of undo of each photo are kept between launches: one file per photo in a
/// folder of the app's, named after the photo's path, as the adjustments of locked photos are
/// (`EditStore`). Never in the photo: the steps are the app's memory, not the photo's look.
public actor EditStepsStore {
    /// What is written: `{"steps": {...}, "version": 1}`.
    private struct Stored: Codable {
        let version: Int
        let steps: EditSteps
    }

    private static let formatVersion = 1
    private nonisolated let directory: URL

    public init(directory: URL) {
        self.directory = directory
    }

    /// The steps kept for the photo at `url`, if any. Reads one small file.
    public nonisolated func load(for url: URL) -> EditSteps? {
        guard let data = try? Data(contentsOf: file(for: url)),
              let stored = try? JSONDecoder().decode(Stored.self, from: data),
              stored.version <= Self.formatVersion
        else { return nil }
        return stored.steps
    }

    /// Keeps the steps of the photo at `url`; steps that take nothing back are forgotten.
    public func save(_ steps: EditSteps, for url: URL) throws {
        let kept = steps.kept
        guard !kept.past.isEmpty else {
            try remove(for: url)
            return
        }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let data = try JSONEncoder().encode(Stored(version: Self.formatVersion, steps: kept))
        try data.write(to: file(for: url), options: .atomic)
    }

    /// Forgets the steps of the photo at `url`.
    public func remove(for url: URL) throws {
        let file = file(for: url)
        guard FileManager.default.fileExists(atPath: file.path) else { return }
        try FileManager.default.removeItem(at: file)
    }

    /// Keeps the folder under `limit` bytes, forgetting the steps written longest ago. Run at
    /// launch, off the main thread.
    public nonisolated func prune(toAtMost limit: Int64) {
        ThumbnailFiles.prune(directory, toAtMost: limit, kind: "json")
    }

    private nonisolated func file(for url: URL) -> URL {
        let digest = SHA256.hash(data: Data(url.standardizedFileURL.path.utf8))
        let name = digest.map { String(format: "%02x", $0) }.joined()
        return directory.appendingPathComponent(name).appendingPathExtension("json")
    }
}
