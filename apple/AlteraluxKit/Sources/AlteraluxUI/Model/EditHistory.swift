import AlteraluxKit
import Foundation
import Observation

/// Remembers what is done to the photos: keeps each photo's adjustments so they are there the
/// next time it is opened, and registers each change so it can be undone.
///
/// A change is what happens between two moments of stillness: a whole drag of a slider, a film
/// chosen, a reset. It is one step of undo, and it is saved once, when the settings settle.
///
/// The steps of each photo are kept between launches too (ADR 0028): the first time a photo is
/// shown in a launch, its earlier steps go back into the undo manager, as long as the photo is
/// still as they left it. A photo only looked at gives them back when another one is shown, so
/// Undo never reaches into photos that are not on screen and were not changed.
@MainActor
@Observable
final class EditHistory {
    /// Whether there is a step to undo, or to redo, in the window's undo manager.
    private(set) var canUndo = false
    private(set) var canRedo = false

    /// The undo manager of the window, where the Edit menu looks. Set by the main screen.
    @ObservationIgnored var undoManager: UndoManager? {
        didSet {
            if undoManager !== oldValue {
                observe()
            }
        }
    }

    /// Puts back the adjustments of a photo when a step is undone or redone.
    @ObservationIgnored var restore: (PhotoItem, DevelopSettings) -> Void = { _, _ in }
    /// Told when adjustments could not be kept anywhere.
    @ObservationIgnored var report: (any Error) -> Void = { _ in }

    @ObservationIgnored private let store: EditStore
    /// Where each photo's steps are kept between launches; `nil` keeps none.
    @ObservationIgnored let steps: EditStepsStore?
    /// The steps of the photos changed or shown in this launch, as they stand now.
    @ObservationIgnored private var photoSteps: [URL: EditSteps] = [:]
    /// The photos whose kept steps were read in this launch, to read them once.
    @ObservationIgnored private var readSteps: Set<URL> = []
    /// The photo on screen whose earlier steps were put back and that was not changed since:
    /// they leave the undo manager when another photo is shown.
    @ObservationIgnored private var lookedAt: PhotoItem?
    /// Whether earlier steps are being put back, which are kept already.
    @ObservationIgnored private var isRestoringSteps = false
    /// The photo whose adjustments are on screen, and how they were when they last stood still.
    @ObservationIgnored private weak var current: PhotoItem?
    @ObservationIgnored private var settled = DevelopSettings()
    @ObservationIgnored private var isChangeOpen = false
    /// The saves, one after the other, so the latest is the one that stays.
    @ObservationIgnored private var saving: Task<Void, Never>?
    /// What is on its way to the photos and not written yet, so a look at what a photo keeps
    /// does not have to wait for the disk. `settings` is `nil` for adjustments being forgotten.
    @ObservationIgnored private var pending: [URL: (settings: DevelopSettings?, write: Int)] = [:]
    @ObservationIgnored private var writes = 0
    @ObservationIgnored private var observers: [any NSObjectProtocol] = []

    /// - Parameter steps: where the steps of undo are kept between launches; `nil` keeps them
    ///   for this launch only.
    init(store: EditStore, steps: EditStepsStore? = nil) {
        self.store = store
        self.steps = steps
    }

    /// The adjustments kept for the photo at `url`, if any.
    func kept(for url: URL) -> DevelopSettings? {
        if let pending = pending[url] {
            return pending.settings
        }
        return store.load(for: url)
    }

    /// Keeps adjustments decided away from the develop screen, for photos that may not be in the
    /// strip: a recipe or a paste on a selection of the library, and their undo. `nil` forgets a
    /// photo's adjustments, as if it had never had any.
    func keep(_ changes: [(photo: URL, settings: DevelopSettings?)]) {
        guard !changes.isEmpty else { return }
        writes += 1
        let write = writes
        for change in changes {
            pending[change.photo] = (change.settings, write)
        }
        saving = Task { [store, previous = saving, report] in
            await previous?.value
            var failure: (any Error)?
            for change in changes {
                do {
                    if let settings = change.settings {
                        try await store.save(settings, for: change.photo)
                    } else {
                        try await store.remove(for: change.photo)
                    }
                } catch {
                    failure = failure ?? error
                }
                if pending[change.photo]?.write == write {
                    pending[change.photo] = nil
                }
            }
            // One message for the whole selection, not one per photo.
            if let failure {
                report(failure)
            }
        }
    }

    /// Starts following `item`: its adjustments as they are now are where a change starts from.
    /// Shown for the first time in this launch, it gets back its earlier steps of undo.
    func follow(_ item: PhotoItem?) {
        if let lookedAt, lookedAt !== item {
            // Only looked at: its earlier steps were not taken up, and leave with it.
            putAwaySteps(of: lookedAt)
        }
        current = item
        settled = item?.settings ?? DevelopSettings()
        isChangeOpen = false
        if let item {
            restoreSteps(of: item)
        }
    }

    /// Called at every change of the adjustments of the photo on screen. The first one after a
    /// moment of stillness opens a step of undo, back to how they stood.
    func change(of item: PhotoItem) {
        guard item === current, !isChangeOpen, item.settings != settled else { return }
        isChangeOpen = true
        if lookedAt === item {
            lookedAt = nil
        }
        register(settled, for: item)
    }

    /// Called when the adjustments of `item` have stood still: closes the step and keeps them.
    func settle(_ item: PhotoItem) {
        if item === current {
            settled = item.settings
            isChangeOpen = false
        }
        guard item.settings != item.keptSettings else { return }
        let settings = item.settings
        let url = item.url
        let kept = item.keptSettings
        let hadAdjustments = item.hasAdjustments
        item.keptSettings = settings
        item.hasAdjustments = true
        writes += 1
        let write = writes
        pending[url] = (settings, write)
        // The steps now lead to these adjustments: kept after them, so they never lead elsewhere.
        photoSteps[url]?.present = settings
        let keptSteps = photoSteps[url]
        saving = Task { [store, steps, previous = saving, report] in
            await previous?.value
            defer {
                if pending[url]?.write == write {
                    pending[url] = nil
                }
            }
            do {
                try await store.save(settings, for: url)
                if let steps, let keptSteps {
                    // Undo across launches is a convenience: failing to keep it says nothing.
                    try? await steps.save(keptSteps, for: url)
                }
            } catch {
                // Not kept after all: the next time the photo settles, it is tried again.
                if item.keptSettings == settings {
                    item.keptSettings = kept
                    item.hasAdjustments = hadAdjustments
                }
                report(error)
            }
        }
    }

    /// Lets go of a photo that leaves the strip: its steps can no longer be undone in this
    /// launch. Those kept come back if the photo is shown again.
    func forget(_ item: PhotoItem) {
        undoManager?.removeAllActions(withTarget: item)
        // The undo manager posts nothing when steps are removed.
        refresh()
        if lookedAt === item {
            lookedAt = nil
        }
        photoSteps[item.url] = nil
        readSteps.remove(item.url)
        if item === current {
            follow(nil)
        }
    }

    func undo() {
        undoManager?.undo()
    }

    func redo() {
        undoManager?.redo()
    }

    /// Waits until everything settled so far is written.
    func waitUntilSaved() async {
        await saving?.value
    }

    /// Registers the way back to `previous` for `item`, as one step, and adds it to the photo's
    /// steps unless it is a step of redo (registered while undoing) or one kept already.
    private func register(_ previous: DevelopSettings, for item: PhotoItem) {
        guard let undoManager else { return }
        if !isRestoringSteps, !undoManager.isUndoing {
            photoSteps[item.url, default: EditSteps(present: item.settings)].push(previous)
        }
        undoManager.beginUndoGrouping()
        undoManager.registerUndo(withTarget: item) { [weak self] item in
            self?.revert(item, to: previous)
        }
        undoManager.endUndoGrouping()
    }

    /// Undoes or redoes a step: puts `settings` back on `item`, and registers the way back.
    private func revert(_ item: PhotoItem, to settings: DevelopSettings) {
        if undoManager?.isUndoing == true {
            photoSteps[item.url]?.pop()
        }
        if lookedAt === item {
            lookedAt = nil
        }
        register(item.settings, for: item)
        if item === current {
            settled = settings
            isChangeOpen = false
        }
        restore(item, settings)
        settle(item)
    }

    /// Puts back the steps kept for `item` from earlier launches, once per launch: only while the
    /// photo is as they left it, and when nothing of it was undone in this launch yet.
    private func restoreSteps(of item: PhotoItem) {
        guard let steps, let undoManager, !undoManager.isUndoing, !undoManager.isRedoing,
              readSteps.insert(item.url).inserted, photoSteps[item.url] == nil,
              item.hasAdjustments, let kept = steps.load(for: item.url),
              kept.present == item.keptSettings, !kept.past.isEmpty
        else { return }
        // The window's undo manager makes one step of what is registered during one event:
        // the earlier steps would come back as a single one. Inside a group already open, they
        // wait for the next time the photo is shown.
        guard undoManager.groupingLevel == 0 else {
            readSteps.remove(item.url)
            return
        }
        photoSteps[item.url] = kept
        isRestoringSteps = true
        let groupsByEvent = undoManager.groupsByEvent
        undoManager.groupsByEvent = false
        // The oldest first: the last one is undone first. Each is a step of its own.
        for previous in kept.past {
            register(previous, for: item)
        }
        undoManager.groupsByEvent = groupsByEvent
        isRestoringSteps = false
        lookedAt = item
        refresh()
    }

    /// Takes the earlier steps of a photo only looked at out of the undo manager. They are read
    /// again if the photo is shown again.
    private func putAwaySteps(of item: PhotoItem) {
        undoManager?.removeAllActions(withTarget: item)
        photoSteps[item.url] = nil
        readSteps.remove(item.url)
        lookedAt = nil
        refresh()
    }

    /// Follows the undo manager, which says nothing to SwiftUI when its stacks change.
    ///
    /// Not its checkpoints: `canRedo` posts one each time it is read, so a refresh on every
    /// checkpoint asks for the next one, and the main thread never rests again after the first step.
    private func observe() {
        let center = NotificationCenter.default
        observers.forEach(center.removeObserver)
        observers = []
        refresh()
        guard let undoManager else { return }
        let names: [Notification.Name] = [
            .NSUndoManagerDidCloseUndoGroup, .NSUndoManagerDidUndoChange, .NSUndoManagerDidRedoChange,
        ]
        observers = names.map { name in
            center.addObserver(forName: name, object: undoManager, queue: .main) { [weak self] _ in
                Task { @MainActor in self?.refresh() }
            }
        }
    }

    private func refresh() {
        canUndo = undoManager?.canUndo ?? false
        canRedo = undoManager?.canRedo ?? false
    }
}
