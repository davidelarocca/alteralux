# Pitfalls

Traps that already cost real time in this project, or came back. Read this list before starting a task; the checkpoint after a compaction names it. Keep about a dozen entries: when one no longer applies (the code that caused it is gone, or a check now catches it), move it to the archive or delete it.

Each entry: what goes wrong, how it shows, and what to do instead. Link the test or check that now catches it, if any.

## Build and tooling

- **The engine and the Xcode project are build products.** A fresh clone or worktree has neither the
  XCFramework nor the generated Xcode project: `swift build` fails on a missing binary target. Run
  `scripts/bootstrap.sh` once. `scripts/verify.sh` rebuilds them when they are missing or stale.
- **`uniffi-bindgen` must start inside the Cargo workspace.** Run from the repository root it fails with
  "could not find Cargo.toml": it calls `cargo metadata`. `scripts/build-engine.sh` runs it from `engine/`.
- **A cached OpenBLAS is tuned for the machine that built it (Linux CI only).** On another CPU the tests
  die with SIGILL. CI builds it with `OPENBLAS_TARGET=GENERIC` and `OPENBLAS_DYNAMIC_ARCH=1`. macOS uses
  Accelerate and is not affected.
- **`open -a` needs an absolute path to the app.** A relative path gives "Unable to find application".
- **XcodeGen gives a target without `INFOPLIST_FILE` the Info.plist it finds in its sources.** The UI
  tests' copy of the app shares the app's sources, and got the app's Info.plist, with the Finder's
  entry and the document types, although its settings named none. It names its own.
- **A stepped `Slider` draws a tick mark per step.** Round in the binding instead, as `ParameterSlider` does.
- **Strings in package views are looked up in the app's string catalog.** A new string in `AlteraluxUI`
  or `DesignSystem` needs its entry in `apple/Alteralux/Resources/Localizable.xcstrings`, or it shows in
  English only.

## Data and tests

- **UI tests must never open the user's real data.** The Debug app has the user's bundle identifier,
  so it shares their container (library, recipes, preferences), and `XCUIApplication.launch()` quits
  their app when it is open. The UI tests launch a copy with an identifier of its own
  (`AlteraluxUnderTest`, ADR 0031) through `TestApp.launchApp`, which passes `-AlteraluxUITests`; the
  user's app launched with it quits at once. They take the screen while they run: on a Mac, only
  when the user agrees (`VERIFY_UI_TESTS=1 scripts/verify.sh full`).
- **XCUITest queries take predicates on attributes, not blocks.** They are evaluated in the app's
  process: `NSPredicate(format: "elementType IN %@ AND label == %@", ...)`, never `NSPredicate { ... }`.
- **On macOS a text's words are in its value, not its label.** A query on `label` never finds the title
  of a `ContentUnavailableView`: `TestApp.waitForElement` looks at both.
- **Launch Services hands a sandboxed caller's files only to an app that claims their type.** The UI
  test runner is sandboxed: opening photos or a folder in an app that claims nothing fails with
  `kLSAppDoesNotClaimTypeErr` (-10820). The tests' copy of the app claims them at the rank None, which
  keeps it out of the Finder's Open With menu.
- **Tests of the Swift packages use the real engine and the submodule's data.** They need the submodule
  checked out (`git submodule update --init`) and the engine built.
- **Tests write only to the temporary folder.** The test charts are generated there and removed.
- **Apple's RAW decoder refuses a RAW that is too small, without an error.** For a DNG of 128 × 96 pixels
  `CIRAWFilter` is created, reports a size of zero and gives an empty image; 192 × 128 works. The test
  RAW (`TestDNG`) is 240 × 160, and `PhotoDecoder` reports an image of no size as unreadable.
- **A fixed wait before a window capture is not enough on a busy runner.** Other suites' main-actor
  work runs inside the run loop the capture spins, and on CI the `ParameterSlider` `long-text`
  snapshot failed at random (12 to 16 s for one test, against under 3 s on a rerun). `Screenshot.draw`
  now captures until two images in a row match, and draws again when the image is blank; a failing
  snapshot prints its reason on a line of its own (`swift-harness snapshot problem:`), and CI uploads
  the images as `failed-snapshots`. CI's macOS (27.0) is not the baselines' (27.2), so there images are
  not compared: a failure there comes from drawing, not from pixels.
- **A new `CIRAWFilter` for every decode is three times slower.** A 1024 px decode takes 65 ms from a
  filter kept alive and 200 ms from a new one. Go through the photo's `PhotoDecoder`; `ImageLoader.load`
  is for a file decoded once.

## UI

- **The window follows the system appearance unless told otherwise.** With a dark viewer and a light
  system the title was unreadable and the photo strip white. The app sets the dark appearance at launch.
- **`onOpenURL` delivers one file of a multi-file open.** Three photos opened together from the Finder
  added one to the strip. The files come from AppKit instead (`OpenFilesDelegate`,
  `application(_:open:)`), which hands over all of them; `OpenFilesTests` covers the delegate, and the
  delivery itself was checked by hand on the built app.
- **`value.formatted()` follows the Mac's language, not the view's.** A number formatted into a `String`
  ignores the `\.locale` of the environment, so a view shown in another language keeps the system's
  decimal separator, and a snapshot changes from one Mac to the next. Use `Text(value, format:)`. The
  snapshots of `ParameterSlider` in `en` and `it` catch it.
- **`Text("a") vs Text(condition ? "a" : "b")`.** A ternary of string literals resolves to `String`, which
  is not localized. Build two `Text` values instead.
- **A system `Slider` takes the keyboard focus only with "Keyboard navigation" on.** With the setting off
  (the default) Tab skips it, so its arrow keys and any `onKeyPress` never run. `.focusable(interactions:
  .edit)` makes a click take the focus too, with a focus ring, and the arrows then move the slider instead
  of going through the photos: the user did not want that. `ParameterSlider` takes the focus only where
  `slidersTakeKeyboardFocus` is on, which the app sets from `NSApp.isFullKeyboardAccessEnabled`. Its accessibility increment is a tenth of the range unless `accessibilityAdjustableAction` says
  otherwise. Caught by `ParameterSliderKeyboardTests`.
- **A trilinear layer filter builds mipmaps on the main thread for every new image.** With
  `minificationFilter = .trilinear` each preview frame cost the main thread about 30 ms at the commit,
  against 0.1 ms with `.linear`, and the sliders stuttered. The viewer asks for mipmaps only when the
  image is shown below half its size (`ImageScrollView.needsMipmaps`, covered by `ViewerTests`).
- **A form's content runs under a scroll bar that is always shown.** With "Show scroll bars: Always" the
  switches of the inspector touched the scroll bar. The form has a wider margin on both sides
  (`.contentMargins(.horizontal, _, for: .scrollContent)`, added to the form's own): a margin on the
  trailing side only left the form off center whenever the scroll bar was not there.
- **A text field does not take the focus in a test process.** `@FocusState` set in `onAppear` works in
  the app and not under `swift test`, where the process is not the active app: keys sent to the window
  go nowhere. A keyboard test makes the field first responder itself, as `FilmPickerTests` does.
- **A gray tint on the system's controls reads as disabled.** A switch that is on looks off, and the
  label of a button in a form takes the tint. The controls keep the accent color
  ([ADR 0006](adr/0006-use-the-systems-controls.md)).
- **A view of our own in the toolbar replaces what the system lays out.** The photo's name between two
  arrows, with the window's title removed, sat in one capsule with the Open button and read as badly
  made. The window keeps `navigationTitle` and `navigationSubtitle`; previous and next are plain toolbar
  buttons beside them.
- **`.onKeyPress(.delete)` does not match the Delete key.** `KeyEquivalent.delete` is U+0008 and the key
  arrives as U+007F: match both.
- **A URL remembers the tags it read.** `resourceValues(forKeys: [.tagNamesKey])` caches on the `URL`,
  and does not see tags written since as the raw attribute `com.apple.metadata:_kMDItemUserTags`. Read
  tags through `PhotoInfoReader.tags(of:)`, which reads the attribute and clears the cache before falling
  back. Set by name through `URLResourceValues.tagNames`, a tag of the user's own loses its color.
- **A symbol in a palette picker is drawn white.** In `.pickerStyle(.palette)` neither `.tint` nor
  `.foregroundStyle` colors an `Image`; it takes its color with `.symbolRenderingMode(.palette)`.
- **A `ShareLink` in a context menu opens its picker at the top of the window.** It has no view to
  point at once the menu closes. Use `.sharePicker(items:)` on the view the menu belongs to: it shows
  `NSSharingServicePicker` relative to that view.
- **`DispatchQueue.main.async` does not run while a test spins the run loop.** A `@MainActor` test is
  itself a job of the main queue, so blocks queued there wait for it to end, while SwiftUI's updates
  go on. Work deferred to "after the menu closes" uses `RunLoop.main.perform(inModes: [.default])`,
  which runs in the spinning loop and only once a menu's tracking is over.
- **A context menu after a view's tap gestures never opens.** On a tile with `onTapGesture` (single,
  double, with modifiers), `.contextMenu` placed after them showed nothing on a secondary click; placed
  before them it works.
- **`ScrollPosition.scrollTo(y:)` counts from the top of the content, not from `contentOffset`.** Under a
  toolbar the offset starts below zero (-52 pt); a position taken from the offset must add the top inset
  back, or the scroll is clamped and nothing moves.
- **Synthesized clicks sent to one process are ignored.** `CGEvent.postToPid` delivers keys, not mouse
  clicks, to a SwiftUI app; checking a gesture in the built app needs real pointer events.
- **A disabled segmented control on glass does not look disabled.** Inside a `GlassGroup` its selected
  segment keeps the accent color, so a switch turned off reads as broken. Do not leave a control there
  that does nothing: make it work, or take it away while it cannot.
- **SwiftUI's `Form` and `List` have no setting for thin scroll bars.** With a mouse connected the system
  draws wide ones that stay. `.thinScrollBars()` finds the `NSScrollView` drawn behind the modifier and sets
  `scrollerStyle = .overlay`, again after each change of the system's preference.
- **Precise scrolling deltas do not mean a trackpad.** Many mice scroll smoothly, in points, and send
  `hasPreciseScrollingDeltas` as a trackpad does: the viewer took the user's wheel for a trackpad and moved
  the photo instead of zooming it. A trackpad's scroll (and a Magic Mouse's) is a gesture, with a `phase`
  and then a `momentumPhase`; a wheel's has neither.
- **Wheel events made with `CGEvent` did not change the viewer** while the real wheel did, and clicks and
  drags made the same way work. Test the wheel's logic by calling `scrollWheel(with:)` with an
  `NSEvent(cgEvent:)`, as `ViewerTests` does, and try the real wheel by hand.
- **A menu command whose shortcut is an arrow alone never runs from the keyboard.** macOS shows the
  arrow beside the item but gives the menu no arrow pressed without Command: View > Next Photo worked
  from the menu and never from the key. The view on screen takes the arrows itself with `onKeyPress`
  (`StepThroughPhotosKeys`, `LibraryGridKeys`). An arrow's `KeyPress` always carries `.numericPad` in
  its modifiers: test for Command, Option, Control and Shift, not for none. Caught by
  `StepThroughPhotosKeysTests`.
- **A Core Image kernel compiled from source at run time needs `[[stitchable]]`.**
  `CIKernel.kernels(withMetalString:)` rejected a kernel declared `extern "C"` with "Cannot find a valid
  stitchable Metal function in the source", and `LensWarp` silently left photos uncorrected. Declare the
  kernel `[[stitchable]] float4 name(coreimage::sampler …, coreimage::destination dest)`. Caught by
  `LensWarpTests.theKernelCompiles`.
- **A SwiftUI alert clears its binding before a `Task` started by its button runs.** The export's
  "Replace / Keep Both / Skip Them" alert cleared `exportWaiting` as it closed, and the button's
  `Task { await model.resumeExport(.keepBoth) }` then found nothing to resume: the export silently stopped.
  Found by driving the built app on 2026-11-21. Take what the button acts on synchronously in its action
  and pass it to the async work (`ExportSheet.resume(_:)`, `AppModel.resumeExport(_:_:)`).
- **An `NSHostingController` that sizes its window from `preferredContentSize` can crash the app.**
  The Finder's panel set `sizingOptions = [.preferredContentSize]` on the controller of an `NSPanel`: the
  window asked for the size while updating constraints, the hosting view asked for constraints again,
  and AppKit raised `NSGenericException` (crash on 2026-11-21, `_postWindowNeedsUpdateConstraints`).
  Host the view with `sizingOptions = []` and set the window's size from the content's own geometry
  (`FinderPanel`).
- **A launch by the Finder's Services menu looks like any other.** `NSApplicationLaunchIsDefaultLaunchKey`
  is true and no launch Apple event reaches the delegate. The service request itself arrives before
  `applicationDidFinishLaunching`: that is the sign (`OpenFilesDelegate`).
- **ImageIO does not give the lens corrections cameras record.** Sony's (`0x7032`, `0x7035`, `0x7037`)
  are in the raw image's SubIFD, Fujifilm's in a TIFF inside the RAF (the offset at byte 100, directory
  `0xF000`), not in the maker note of its JPEG, and Nikon's in a blob in tag `0xC7D5`; ImageIO's
  properties leave them all out. Read them from the files (`Lens/*LensData.swift`); in a probe, look in
  every sub-directory.
- **Apple's decoder treats vignetting differently by maker.** Measured against the sensor's own values
  on 2026-11-21: it lifts Nikon's always, even with its lens correction off, and never Sony's or
  Fujifilm's; toggling its lens correction shows none of this. Adding vignetting where it already does
  corrects twice: check a new maker against the sensor first (`CameraMaker.appleLiftsVignetting`).
- **A DNG with a small fault in its tags is no DNG at all for the system's decoders.** The DJI Osmo
  Action writes the DNG version tags (50706, 50707) as five bytes where the format has four: Core
  Image gives a RAW filter with no output and no size, ImageIO no image, and nothing says why
  (seen on 2026-11-21 on a raw.pixls.us sample, found on 2026-11-23 by reading the file's
  directory). `MendedDNG` hands the decoders the file's bytes with the two tags cut to four; the
  file is not changed. A RAW that does not open while its EXIF reads fine: look at its tags first.
- **Changing a `Data` mapped from a file crashes with no message** (a bus error, nothing in the
  test's output): `Data(contentsOf:options: .mappedIfSafe)` is for reading. Read the file plainly
  when its bytes are to be changed.
- **A lensfun record's name is not the lens's.** A Ricoh GR III sample (raw.pixls.us, 2026-11-21) got
  "Ricoh GR III & compatibles + GW-4", which read as the profile of the wide converter the photo
  did not have. It is the only record of the camera and holds both: the camera's own lens at 18.3
  mm and the lens with the converter at 13.8 mm. The correction, taken at the photo's focal
  length, was right; the name was not. A fixed lens is now named after its camera (2026-11-23).
- **A lens can report another maker's name.** The user's Viltrox 56mm F1.4 on a ZV-E10M2 writes
  "56mm F1.4 DC DN | Contemporary 018", Sigma's name, so lensfun matched the Sigma's profile to it
  until the camera's own corrections came first (2026-11-21). A lensfun profile chosen by name is a
  guess for third-party lenses.
- **A Core Image kernel that asks for the whole input for every tile hangs a RAW.** The camera's lens
  correction kernel returned the whole photo from its ROI callback: Core Image renders a large RAW in
  tiles and decoded it again for each one, and a preview never finished (2026-11-21, after #53; the
  tests used small pictures, rendered in one piece). Ask for the tile widened by the farthest the
  kernel moves a pixel (`CameraLensCorrection.largestShift()`); test a kernel on a camera-sized picture
  rendered in bands.
- **A `DisclosureGroup` inside a collapsible `Section` of a `Form` does not open on macOS.** Neither a
  click nor an accessibility press reaches it, and its binding is never set (seen on 2026-11-22 with
  "More adjustments" in the inspector). Use another collapsible section right under it
  (an `InspectorSection`, as the inspector's detail groups are: `DetailGroup`).
- **Reading `UndoManager.canRedo` posts a checkpoint notification.** An observer of
  `NSUndoManagerCheckpoint` that reads it asks for the next checkpoint without end: the app looked
  fine and kept its main thread busy from the first undoable step until it was quit (sampled on
  2026-11-25; in the code since the first undo). Follow the group, undo and redo notifications,
  and refresh by hand where the undo manager posts nothing (`removeAllActions(withTarget:)`).
  Caught by `theUndoManagerIsLeftAloneOnceAStepIsDone`.
