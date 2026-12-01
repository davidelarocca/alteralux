# ADR-0031: UI tests drive a copy of the app with an identity of its own

- Status: Accepted
- Date: 2026-12-01

## Context

Step 11 of the roadmap asks for a UI test target (XCUITest) that audits each main screen for
accessibility, layout at the window's minimum size and keyboard focus, with the helpers of the
swift-harness setup (`AccessibilityAudit`, `LayoutAudit`, `FocusOrder`).

XCUITest launches the app it tests. The Debug build has the user's bundle identifier, so it shares
the user's sandbox container: their library (folders of their own photos), recipes, edits, undo steps,
preferences and window frames. `XCUIApplication.launch()` also terminates a running instance of the
app first. The tests resize the window, click and type, and on macOS the pictures XCTest takes of a
failure are of the whole screen. The project's rule for tests (`.claude/rules/tests.md`) is that a UI
test launches the app on its own data, never the user's.

The user develops photos with this app on the Mac it is built on. A run of the UI tests takes the
screen for a few minutes. On 2026-12-01 the user chose that they run on CI at every change, and on
their Mac only when they ask.

## Decision

- **A copy of the app, `AlteraluxUnderTest`**, is built from the app's own definition (an XcodeGen
  target template in `apple/project.yml`) with the bundle identifier
  `io.github.davidelarocca.alteralux.uitests`: the system gives it a container of its own. Its own
  Info.plist (`apple/AlteraluxUnderTest/Info.plist`) has no Finder entry, and claims photos and
  folders at the rank None: Launch Services hands a sandboxed caller's files only to an app that
  claims their type, and with that rank the copy is never offered in the Finder's Open With menu
  (checked on a Mac where it was built). It leaves out the Shortcuts action. It adds nothing to the
  user's menus. Only the scheme's test action builds it.
- **The copy keeps nothing between launches**: `TestCopy.freshModel()` gives it a model whose library,
  recipes, edits and undo steps live in a temporary folder of its container, emptied at launch, and
  clears its preferences, window frames included.
- **Every UI test launches it through `TestApp.launchApp`**, with `-AlteraluxUITests YES` (declared in
  `uiTests.isolation` of `.claude/swift-harness.json`), a language (English, or Italian where the
  layout is checked) and `-ApplePersistenceIgnoreState YES`. The user's app launched with that argument
  quits before reading anything (`TestCopy.refuse()`): a test pointed at the wrong app cannot open the
  user's library. Photos are handed to the copy as the Finder hands them
  (`NSWorkspace.open(_:withApplicationAt:configuration:)`), from the test bundle's resources: three
  small pictures drawn for the tests and the RAW of a gray card. The test runner is sandboxed, and
  files it wrote at run time would sit in its container, which the copy should not have to read.
- **No pictures of the screen**: the scheme keeps no automatic screenshots
  (`captureScreenshotsAutomatically: false`).
- **Where they run**: CI runs them in `scripts/verify.sh full`, after turning on Automation Mode
  without a password and Keyboard navigation. On a Mac, full mode only builds them, unless asked with
  `VERIFY_UI_TESTS=1 scripts/verify.sh full`; fast mode does not build them.

## Alternatives considered

| Option | Why not |
|---|---|
| Launch arguments that point the app's stores at a test folder, the usual way | The app's own stores could move, but not what AppKit keeps in the app's preferences and container (window frames, restored windows), and launching would still quit the user's app when it is open: same bundle identifier. |
| A build configuration with another bundle identifier | The packages would be built a second time in that configuration; the target shares the Debug build of the packages and only builds the app's shell twice. |
| Run the UI tests on the user's Mac before every merge | They take the screen for minutes, while the user may be working; the user chose CI. |
| Save the user's container before the tests and put it back after | A run stopped halfway leaves their data changed, and the tests would still see their photos. |

## Consequences

- The two apps cannot drift apart: they share one definition, and a test (`TestCopyTests`) checks that
  the identifier the code accepts is the one the project gives the copy.
- What the copy leaves out is not covered by the UI tests: the Finder's entry, the document types and
  the Shortcuts action. Their logic stays covered by the tests of the app model.
- A screen that fails an audit is reported by CI, on the pull request and after a merge; a full
  verification on a Mac only compiles the tests unless asked to run them.
- The Debug products hold a second app bundle, with its own copy of the engine's data and lensfun's
  database.
