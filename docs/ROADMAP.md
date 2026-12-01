# Roadmap

What is done, what is being done and what comes next. Keep it current: it is where a new session starts.
Where the product is going, and what version 1.0 means, is in [VISION.md](VISION.md).

## Done

- **Engine bridge** (`engine/crates/alteralux-ffi`): the upstream engine exposed to Swift through UniFFI,
  with tests that compare its output with the upstream pipeline.
- **AlteraluxKit**: image decoding (RAW through `CIRAWFilter`, each preview decoded at its size),
  white balance for RAW files, settings, rendering, export with color management, covered by tests on
  the real engine.
- **The app**: one window with the viewer (zoom, fit, 100%), the strip of open photos, comparison with the
  original, the adjustments inspector and export. English and Italian. Sandboxed.
- **Structure**: design system and screens in Swift packages, the app target as a shell.
- **Formatting**: the Swift code is formatted with `swiftformat` (`.swiftformat`). `LayoutContract.swift`, copied
  from the swift-harness templates, is excluded so it can still be compared with the plugin's copy.
- **CI**: Rust tests on Linux; on macOS the engine build, the checks of `scripts/verify.sh full`, a launch
  smoke test with a screenshot, and the packaged app as an artifact.

## Verified, and not yet verified

- Verified by tests: the bridge does not change the engine's pixels; row and channel order end to end;
  parameter mapping; size, bit depth and embedded profile of exported files.
- Verified on a CI Mac: the app builds, launches, opens an image and shows it developed.
- Verified by driving the built app on a Mac (2026-11-19, through its menus and controls, with generated
  pictures of 1.5, 24 and 1.5 megapixels, one stored rotated): opening a photo, orientation, the strip,
  previous and next, fit, 100%, zoom in and out, comparison with the original, every slider and toggle,
  adjustments kept per photo, reset, slide and negative films, the window's minimum size, the inspector
  toggle, export to JPEG (sRGB) and 16-bit TIFF (Display P3) with the expected size, depth and profile,
  removing photos.
- Measured on an Apple M5 with 16 GB (generated 16-bit TIFF, GPU backend): a preview update takes about
  0.1 s at any size; the full-resolution render for the 100% view and for export takes about 0.6 s at
  12 MP, 1.8 s at 24 MP, 5.3 s at 45 MP and 9.2 s at 60 MP.
- Measured on the same Mac on 2026-11-20, where the time of one preview update at 2048 px went (24 MP
  source, default settings): 60 to 70 ms of GPU work (25 ms with every effect off; halation adds 18,
  the couplers 15, sharpening 4, grain 2), 6 ms to prepare and read back, 12 ms to copy the pixels
  into Swift (1 ms in Rust: the rest is the bridge's copy), and 31 ms on the main thread to put the
  frame on screen, because of the layer's mipmaps. Moving the exposure, the print filters or the
  preflash adds 9 ms: the engine recalibrates the pipeline, and 7.5 ms of that is upstream reloading
  its spectral table and rebuilding its lookup table (loading the two profiles is 0.8 ms). At 1024 px
  the whole engine call takes 15 to 25 ms. Scaling the 24 MP source for a preview size takes about
  250 ms, once per size. In a large window on a 4K display the fitted photo needs
  more than 2048 px, so every update was a full-resolution render: 1.0 to 1.2 s at 24 MP.
- Measured on the same Mac on 2026-11-20, one preview update of a 24 MP source by size, once the
  source is scaled for it: 90 ms at 2048 px, 145 at 2560, 230 at 3072, 320 at 3584, 450 at 4096,
  740 at 5120, 1050 at full resolution. Scaling the source for a size takes 250 to 370 ms, once.
- Measured on the same Mac on 2026-11-20 with a real RAW (Sony ILCE-7M3, 24 MP, a public-domain sample
  from raw.pixls.us), before and after
  [ADR 0007](adr/0007-decode-each-preview-at-its-size.md). Before: the first picture 1.6 s after
  opening (1.15 s to decode the whole photo and hand it to the engine, 0.45 s for the first preview).
  After: the first picture in 0.4 to 0.6 s; a temperature drag shows a frame every 90 ms at 1024 px
  and the settled preview 0.35 s after the release; an exposure drag shows a frame every 32 ms; a
  zoom to 100% takes 1.2 s once the whole photo is decoded, which happens ahead of need.
- Verified by driving the built app on 2026-11-20 with the same RAW and a 24 MP TIFF: the RAW opens
  and is developed with the right orientation and plausible colors; temperature and tint start from
  the camera's values (4490 K, 8), a lower temperature turns the photo cooler and a higher one
  warmer, Reset Adjustments goes back to the camera's values, each photo keeps its own white balance
  when the selection changes, and on the TIFF the two sliders are dimmed, do not move and carry
  their note. It is the only camera file tried so far.
- Verified by driving the built app on 2026-11-20: adjustments made on a RAW are in the photo's
  extended attribute and come back after quitting and opening the photo again; a photo made read-only
  keeps them in the app's container and gets them back too; two changes are undone and redone as two
  steps by the toolbar's buttons and by Command-Z and Shift-Command-Z; the toolbar fits the window at
  its minimum size.
- Verified on 2026-11-20 with a throwaway probe app signed with this app's two entitlements: inside a
  folder handed to the app, a security-scoped bookmark is resolved again after a relaunch, files are
  listed, read, moved, copied and trashed, Finder tags and extended attributes are read and written,
  a file can be created beside a photo, and changes are reported by FSEvents. No entitlement has to
  be added for the library. Moving into a folder that was not handed over fails (Cocoa error 513).
- Measured on 2026-11-20 on 40 RAW and 40 TIFF files of 24 MP, for a 480 px thumbnail: from the
  preview embedded in a RAW, 12 ms a file (0.15 s for 40, eight at a time); from a TIFF, 0.6 s a file
  whatever the way, 4.7 s for 40 with ImageIO eight at a time and 20 s with QuickLook, which does not
  gain from concurrency.
- Verified by driving the built app on 2026-11-20: a folder opened from the Finder is added to the
  library and shown (eight photos, an upright one whole, a folder inside it in the list); a photo is
  developed from the grid with the folder's photos in the strip; back in the library it has its
  mark; after quitting, the app opens on the library with the folder remembered.
- Verified by driving the built app on 2026-11-20: a selected photo brings up the bar of actions;
  discarded, it leaves the grid (seven of eight), carries the mark as an extended attribute and is
  still on disk; the counts read right in Italian ("1 selezionata").
- Verified by driving the built app on 2026-11-20, on a folder of test pictures: a recipe saved from
  the toolbar (the name asked, the Save button waiting for it) is a file in the app's folder without
  a white balance; given to another photo it changes its film, is written into the photo, and is
  undone and redone from the toolbar; from the library's bar it reaches the selected photo and Undo
  in the Edit menu takes it back; Copy Adjustments and Paste Adjustments give a photo the look of
  another, with its mark in the grid, and Undo leaves it without adjustments and without mark; the
  export of a selection writes into "Sviluppate" beside the originals under the name of the photo
  and its film, a 24-megapixel picture at its full size, with the progress on screen; the bar of
  the selection in Italian at the smallest window. This was before the recipes became a menu and
  the export sheet took its new shape: those two are covered by tests and snapshots, not yet seen
  in the built app.
- Measured on 2026-11-24 (Apple M5, the GPU backend, strips of gray developed at 1024, 2048 and
  6144 px with Kodak Portra 400 and Gold 200; kept by `PreviewFidelityTests`), how close a preview is
  to the exported photo seen at the same size. Halation: the standard preview (2048 px) adds 0.96 of
  the export's red glow around a lamp, the lighter preview shown while a control moves (1024 px)
  0.87, and there less of its green and blue, so the glow is redder while the control moves. Grain: a
  preview shown pixel for pixel has about two thirds of the export's grain (0.66 at 2048 px, 0.62 at
  1024 px), and 0.87 when the standard preview is shown at half its size; the 100% view is the
  export's own render. The engine blurs the grain by 0.65 pixels whatever the size of the picture.
  Sharpening, measured the same way on a fence of bars: the scan's sharpening, whose radius is in
  pixels too (0.7), changes the standard preview 3.0 times as much as the export seen at that size,
  and the lighter preview 5.7 times: a fitted photo looks crisper than its export.
  Changed on 2026-11-25 ([ADR 0023](adr/0023-a-preview-looks-like-the-photo-seen-at-its-size.md)):
  a preview gets the grain's blur and the sharpening's strength the photo has once seen at its size;
  the grain is now 1.03 and 0.98 of the export's, the sharpening 1.24 and 1.09 times. On
  the same strips the GPU's halation adds 0.79, 0.56 and 0.39 of the red, green and blue light the
  CPU backend's adds: the two upstream backends do not develop the same halation (see "Export
  precision" below).
- **Not verified yet, recipes with their files** (2026-11-24, ADR 0021): covered by tests of the
  model and of the store and drawn by a test in Italian (the save sheet, the editor, the recipe's
  page, the Finder's panel); not yet seen in the built app: saving a recipe from the toolbar with its
  files, changing and duplicating one in the Recipes window, "Develop with…" in the library's bar at
  the window's smallest size in Italian, the Finder's entry with one recipe and with several, and the
  workflows kept before turning into recipes at the first launch.
- **Not verified yet**: several photos selected at once in the built app (a recipe and an export for
  many are covered by tests of the app model); the export into a folder chosen in the panel; stopping
  an export halfway; the menus of the bar (Move to, Copy to, Tag) and the emptying into the Trash by
  hand in the built app (they are covered by tests of the app model); RAW files of other cameras, their
  highlights and metadata; how a white balance drag feels under the hand (it is timed through the app
  model, not by hand); drag and drop, trackpad gestures, and the Open panel.

## Next, in this order

Decided on 2026-11-19, towards version 1.0 as described in [VISION.md](VISION.md). One branch and one
pull request per step, or per part of a long one; a merged branch is deleted.

1. **Defects found by driving the app.** Fixed on 2026-11-19, each with tests and checked again on the
   built app: several files opened at once, the keyboard and accessibility steps of `ParameterSlider`,
   black and white films printed on a color paper, the export file name, and commands enabled with
   nothing to act on. Fixed on 2026-11-20: a black and white paper no longer shows the yellow and
   magenta filters, and the film and the paper measured at several development times (Kodak
   Double-X, Kodak 2302) offer them, the middle one first; checked in the built app, where 12 minutes
   gives a brighter, harder print than 4. Fixed on 2026-11-23: the DNG of a DJI Osmo Action, which
   the system's decoders refuse for a fault in its version tags, opens (`MendedDNG`; developed from
   a raw.pixls.us sample by the app's own decoder and renderer, not yet seen in the built app); the
   lensfun profile of a camera with a fixed lens is named after the camera in the inspector (a
   Ricoh GR III read "+ GW-4", the converter its record also holds; the correction itself was
   right).
2. **The interface redrawn** in the visual direction of the vision: the structure the mockups of
   2026-11-20 settled, built from the system's controls
   ([ADR 0006](adr/0006-use-the-systems-controls.md)). Done: the slider (the system's, filled from the
   neutral point, with keyboard and accessibility by step), the film as the heading and its list with
   an emblem per film, collapsible sections that show their values, previous and next in the toolbar
   beside the window's title, the zoom controls under the photo, with snapshots and `KeyboardCheck`
   tests. Changed on 2026-11-20 night, seen in the built app: the toolbar's buttons in four groups
   (undo and redo; crop and the original; Recipe and export; the adjustments), the zoom on the row
   of the strip, at its trailing end, and the paper's name written whole under its caption; the
   size and time of each render are no longer on screen but in the system log (category
   `render`). The sliders keep their title above them: one row per slider was proposed and
   turned down. The film list has the system's search field (`SearchField`, with the
   magnifying glass and the button that clears it), no lines between the films, and grows
   with the window: 13 films in view at the default size instead of 8. The zoomed photo's
   scroll bars are the thin ones that show while scrolling, even with a mouse connected, and so
   are the panels' (`thinScrollBars()`: the adjustments, the library, its folders, the films).
   A mouse's wheel zooms the photo about the pointer, two fingers on a trackpad move it, and
   Command with any scroll zooms (a Magic Mouse scrolls as a trackpad does); a drag moves a
   photo larger than the view, with the hand pointer. The crop's controls float over the bottom of the photo on the system's
   glass (`GlassGroup`): the shape of the frame, which opens its list upward inside the window,
   upright or lying down, turn, mirror, the straightening in degrees on one row and Reset, with
   Cancel and Done round beside them; on a narrow window the straightening takes a row of its
   own. Controls in the toolbar were tried and turned down. The zoom floated on the same glass
   over the photo's bottom trailing corner until 2026-12-01, when it moved into the bar under the photo
   (ADR 0030), and the library's selection bar is on glass too; the
   titles of the buttons on glass are white, dimmed only when disabled. The toolbar's Recipe
   button is its symbol alone; its menu opens inside the window and has no submenus: renaming
   and deleting moved to a sheet, Manage Recipes…. The inspector's pop-up buttons (paper, film
   format, development times) are `WindowPopUp`s: their menus stay inside the window near its
   edges. Still open:
   - The toolbar's other items of the vision arrive with their steps: the way back to the folder
     (step 6), undo and redo (step 5), crop (step 8), Recipe (step 7). Until the library exists, Open
     stands where the way back will be.
   - Done on 2026-11-20: View > Show Strip (Option-Command-S) hides the strip of thumbnails for
     more room, and the choice is kept.
   - Asked on 2026-12-01, with Negs (another spektrafilm app) as the example of intuitive controls,
     chosen by the user in this order: (1) the inspector on two pages, Basics and Lab; (2) one main
     control per group, its switch on the group's title, the rest opened in place; (3) the film and
     the paper under the photo, and the recipes as tiles with a preview. Done, the first
     ([ADR 0027](adr/0027-the-inspector-has-a-basics-page-and-a-lab-page.md)): Basics holds the shot,
     Lab the film, the print and the scan, chosen with a segmented control that stays in view.
     The halation stays with the lens in Basics (the user's word, again on 2026-12-01), and is
     called Halation in Italian too: the user looked for it by that name and did not recognize
     "Alone". Done, the second ([ADR 0029](adr/0029-each-group-shows-its-main-control.md)): each
     group shows its main control, with its switch where it can be turned off, and "N more
     controls…" opens the rest in place (`MoreControls`); the closed group sections are gone and
     the halation is whole with the lens. Done, the third
     ([ADR 0030](adr/0030-film-and-paper-under-the-photo-recipes-as-tiles.md)): the film and the paper
     are two buttons in a bar under the photo, each opening its list above it, with a lock between them
     that keeps the paper when the film changes ("None" in the papers' list scans the film directly);
     the recipes are the inspector's third page, tiles of the photo on screen developed with each, the
     one the photo has outlined, opened by the toolbar's Recipes button, which replaced the Recipe menu.
     Asked the same day: the zoom no longer floats over the photo ("una bolla che sembra off con tutto il
     resto e poi soverchia l'immagine"); it is at the trailing end of the same bar, with fit and 100%, a
     step out and in and the scale, and without its slider (the wheel, a trackpad and the View menu zoom).
3. **Immediate editing.** Measured on 2026-11-20 (see above). Done: the viewer no longer builds
   mipmaps for every frame; while the settings change the preview is rendered at 1024 px, then at the
   size the viewer needs; `PreviewBudgetTests` keeps a preview update under 50 ms at 1024 px and under
   200 ms at 2048 px on a Mac's GPU (on CI, whose virtual GPU is several times slower, it checks only
   that the lighter preview costs much less than the standard one); the preview is rendered at the
   size the viewer shows the photo, in steps of 512 px from 2048, so a photo fitted in a large
   window gets 2560 or 3072 px and not the full resolution (`PreviewSize`). Still open, in this
   order:
   - Let a lighter render overtake a slow one in progress. Measured on 2026-11-20: the engine has
     no way to stop a render, and a 1024 px render asked 100 ms into a full-resolution one of 24 MP
     (1.05 s) waits 730 ms, for the GPU, even from another thread. Done here: a slow render starts
     only after the settings have been still for a while, so a short pause does not start one. What
     is left is upstream: a way to abandon a render between its stages.
   - No round trip of the pixels through main memory (see "GPU texture sharing" and "100% view" below).
   - The 7.5 ms of recalibration on exposure, filters and preflash are inside the upstream engine: to
     propose upstream, not to patch here.
   - Not measured yet: what SwiftUI redraws while a slider moves (needs Instruments on the app).
4. **White balance** (temperature and tint) from the RAW decoder. Done: two sliders at the top of the
   Camera section, starting from what the camera recorded, for RAW files only (other files show, in
   their place, one line that says so); every preview decoded at its size by a decoder kept for the photo
   ([ADR 0007](adr/0007-decode-each-preview-at-its-size.md)); tests on a RAW the tests write
   themselves. Still open:
   - Done on 2026-11-26: the temperature slider moves evenly in mired (`SliderScale.reciprocal`), so
     2000 to 3000 K is no longer squeezed into a few points while 8000 to 12000 K takes a third of
     the track. To judge in the app by the owner.
   - The original shown for the comparison is the system's rendering, with the camera's white balance
     and at 2048 px at most.
   - Done: the automatic white balance (ADR 0011, 0020, 0022) and, on 2026-11-26, the dropper on the
     White balance title ([ADR 0024](adr/0024-the-dropper-makes-the-point-clicked-gray.md)): a click
     on the photo makes that point gray, as a white balance chosen by hand, one step of undo. Not yet
     seen picking a point in the built app.
5. **Edits that persist**, with undo and redo. Done: each photo's adjustments are kept in the photo
   itself, as an extended attribute, and in a folder of the app's when the photo cannot be written
   ([ADR 0008](adr/0008-keep-edits-in-the-photo.md)); they are read back when the photo is opened;
   undo and redo through the window's own undo manager, one step per change, with two buttons in the
   toolbar. Still open:
   - A sidecar beside the photo, for services that drop extended attributes: possible only inside
     folders the user adds, so with the library.
   - Done on 2026-12-01, asked by the user: a photo's steps of undo are kept between launches, the
     last 50, in the app's folder; opened again, the photo is undone through them while it is as
     they left it ([ADR 0028](adr/0028-a-photos-undo-steps-are-kept-between-launches.md)). What
     was done to the library (discard, move, a recipe on a selection) is undone in the launch only.
   - Done on 2026-11-24: what is saved says which film model it was made with (the upstream
     engine's version, `FilmModel`), beside a photo's adjustments and in a recipe, so a look made
     before an engine update can be told apart. Nothing reads it yet, and nothing is said to the
     user: what to do with an earlier look (keep its model, or say that it changed) is to decide
     when the engine is first updated.
   - Fixed on 2026-11-24, found by reading `EditStore`: a photo adjusted, then locked (or on a
     disk turned read-only), then adjusted again came back with the earlier adjustments after a
     relaunch. The later ones were kept in the app's folder, and the photo's own were read first.
     What the app's folder keeps now says which file it was kept for (its size and date), and is
     read first while that file is the one at the path.
   - Fixed on 2026-11-20: in Italian Redo read "Ripristina", just above "Ripristina regolazioni"; it is
     "Ripeti", as macOS says it.
6. **The library**: the folders the user adds, shown as they are on disk, a grid of their photos, and
   the actions on a selection (move, copy, tag with the Finder's tags, discard). Done, the first part:
   folders added from a panel, the File menu, a drop or the Finder, and remembered between launches;
   the list of folders with the ones inside them and their counts; the grid with names, a mark on the
   photos that have adjustments and a filter for them; the size of the thumbnails; a double-click or
   Return to develop, with the folder's photos in the strip, and the way back in the toolbar; changes
   on disk noticed. The second part: with photos selected, a bar to move and copy them to another
   folder of the library, to put Finder tags on them (on, off or mixed for a selection) and to discard
   them; discarding marks a photo in the photo itself and hides it, a filter shows the discarded ones,
   where they are taken back or emptied into the Trash after a confirmation; discarding and moving
   can be undone. Still open:
   - Moving and copying go only to folders of the library: a destination outside it has to be added
     first. Copying and tagging are not steps of undo.
   - Done on 2026-11-26, chosen by the user: a photo with adjustments is shown in the grid and in
     the strip developed with them, in the shape of its frame, and kept on disk
     (`DevelopedThumbnails`, [ADR 0025](adr/0025-the-grid-shows-a-photo-as-it-was-developed.md)); a
     photo never developed keeps the camera's preview.
   - Fixed on 2026-11-20: the arrow keys move in every direction, a folder that cannot be added
     says why, and the thumbnails kept on disk are pruned at launch to 512 MB, oldest first.
   - Done on 2026-11-24, asked by the user: the strip marks the photos that have adjustments, with
     the grid's own mark (`PhotoMark`), so one that was touched is told from one that was not.
   - Done on 2026-11-25, asked by the user: a thumbnail of the strip has a menu of its own
     (`StripPhotoMenu`), where it had "Remove from Strip" alone: Show in Finder, Recipe, Export,
     Share, Tags, Copy, Paste and Reset Adjustments, Discard, Move to Trash. It acts on that
     photo, and the one on screen stays. The strip shows a photo's colored tags as dots in a
     corner of its thumbnail (`TagMark`), and the mark of a discarded photo.
   - Done on 2026-11-25, asked by the user: "Remove from Strip" leaves the thumbnail's menu, and
     Discard is what takes a photo out of the strip, as it takes it out of the grid; undo puts it
     back in its place. The View menu's command (Command-Delete) discards the photo on screen. A
     photo that is not of the folder on screen cannot be discarded: for it alone the command is
     still "Remove from Strip".
   - Done on 2026-11-26, chosen by the user: photos opened outside the library's folders (from the
     Finder, the Open panel or a drop) are remembered and shown under Opened Photos, the sidebar's
     first entry while there are any; their menu leaves out what needs their folder
     ([ADR 0026](adr/0026-photos-opened-on-their-own-are-remembered.md)).
   - Recipe and export for a selection come with step 7.
7. **Recipes** (the looks of earlier notes): save and apply, copy between photos, export several
   photos, adaptive to exposure and temperature. Done, the first part
   ([ADR 0009](adr/0009-recipes-are-looks-kept-by-the-app.md)): a recipe is a look under a name,
   everything but the white balance, kept by the app; one Recipe menu, in the toolbar (the inspector's
   Recipes page since 2026-12-01, ADR 0030) and in the bar of the library's selection, gives a recipe to the photo on screen or to the selected photos (one
   undo takes it back from all), saves the look on screen as a new recipe, renames and deletes;
   Copy Adjustments and Paste Adjustments in the Edit menu; the selected photos of the library are
   exported in one go, each with its own adjustments, at the original size or a smaller one, into a
   folder "Developed" beside the originals or into one folder, asking whether to replace, keep both
   or skip when the photos were exported there before (with the same film or another), with one progress, a way to stop,
   and at the end only the photos that failed. Sheets share one shape (`FormSheet`), drawn after the
   system's alert. Still open:
   - Adaptive recipes: done on 2026-11-21 ([ADR 0011](adr/0011-recipes-adapt-to-each-photo.md)). A
     recipe can adapt to each photo (a switch in the recipe sheet): given to a photo, it turns the meter
     on and the white balance to automatic, unless the photo's was chosen by hand. A "Automatic white
     balance" switch in the Camera section measures the photo's light and keeps the camera's white
     balance unless it is far off. Seen in the built app on the test RAW. Changed the same day after
     measuring 126 of the user's RAWs: a white balance the camera chose itself is kept (ADR 0011).
     Still to judge on real photos whose white balance was set by hand: the thresholds.
     Moved on 2026-11-21 from the recipe to the workflow, at the user's request
     ([ADR 0014](adr/0014-finder-and-shortcuts-hand-photos-to-the-app.md)): a recipe given in the app is
     given as it is, and a workflow says whether it adapts.
   - Recipes are in the order of their names, and deleting one asks first but is not a step of undo.
     Recipe files cannot be imported or handed to someone else yet.
   - The export's progress is the system's bar, not the print coming up in the developer of the
     vision. Photos opened one by one, outside the library, are exported one at a time.
   - Fixed on 2026-11-20: a photo of the strip that receives a recipe from the library showed its
     old look in the strip until it was opened; it is developed small at once.
8. **Crop and straighten.** Decided on 2026-11-20
   ([ADR 0010](adr/0010-crop-before-the-engine.md)): the photo is framed before the engine, so the
   grain keeps its size relative to the finished picture; the frame belongs to the photo, not to
   recipes. Done: Crop in the toolbar, in the photo's menu and in the Edit menu (Option-Command-C)
   shows the whole photo developed with a frame over it, as Photos does: its edges, corners and
   inside are dragged; a shape (free, the photo's own, square, 4:5, 2:3, 9:16, upright or lying
   down); a slider straightens the photo up to 45 degrees either way, and the frame shrinks to stay
   inside the turned photo and comes back when it is turned back; Reset, Cancel (Escape) and Done
   (Return), which is one step of undo. The previews, the 100% view, the strip and the exports are
   all of the framed picture. Seen in the built app on 2026-11-20 with real pointer drags. Also
   done: a quarter turn to the left and a mirror, in the crop bar, before the straightening (seen
   in the built app). Return and Escape were tried by the user in the built app. Still open: the
   library's thumbnails show the whole photo, as they show no other adjustment.
9. **Camera and lens corrections.** Brought forward on 2026-11-21 together with step 10, at the user's
   request: workflows, adaptive recipes and lens corrections arrive together, in this order. Done, the
   first part ([ADR 0011](adr/0011-recipes-adapt-to-each-photo.md)): a "Lens correction" switch in the
   Camera section, on for new photos, applied by Apple's RAW decoder where it knows the lens, with a
   line that says so where it does not; photos developed before keep what the decoder did on its own.
   Done, the second part ([ADR 0012](adr/0012-lens-profiles-from-lensfun.md)): for the RAWs whose lens
   Apple's decoder does not know, lensfun's database (`third_party/lensfun`, unmodified, CC BY-SA 3.0,
   credited in the About panel and the README), read at launch in a fraction of a second; the camera
   and lens the photo names are matched as lensfun matches them, the corrections interpolated at its
   focal length, aperture and distance, and applied by a Core Image kernel (distortion with the
   picture enlarged to fill the frame, colored fringes, vignetting) before the frame; the inspector
   names the profile. Seen in the built app on a test RAW that names a Sony A7 III and the FE 24-70mm
   GM. Measured on 2026-11-21 on 126 of the user's RAWs (numbers only): a Sony ZV-E10 with a Viltrox
   56mm F1.7 E, which neither Apple's decoder nor lensfun knows.
   Done, the third part ([ADR 0015](adr/0015-the-cameras-own-lens-corrections.md)), asked by the user
   on 2026-11-21 for every maker, vignetting included: the corrections Sony, Fujifilm, Nikon Z,
   Olympus/OM System and Panasonic cameras record in each RAW, read as darktable and ART read them and
   applied by a kernel of their own; the geometry by Apple's decoder, then the camera, then lensfun;
   the vignetting by the camera wherever Apple's decoder leaves it (always for Sony and Fujifilm),
   then lensfun. The readings match Apple's own correction to a few pixels on samples of every maker.
   All 920 of the user's Sony RAWs carry them; the Viltrox 56mm and 25mm on the ZV-E10, which nobody
   corrected, now are. Not read: older Sony bodies' enciphered block; Canon records nothing readable;
   DNG opcodes are Apple's decoder's. To be judged by the user's eye: Sony's vignetting, on a plain
   sky or wall at full aperture (the least certain reading; ART's, about -1 EV in the corners at f/1.4). Still open: how well lensfun covers the user's own lenses, and the look of the correction on
   real photos; photos that are not RAW are not corrected (their camera may have done it already).
10. **Recipes and workflows, from the app and the Finder.** Decided with the user on 2026-11-21: a
   workflow is a recipe and what to do with it (format, size, where to save, such as a folder beside the
   originals). Recipes and workflows are managed in one window, each recipe with its workflows; renaming
   a recipe carries to its workflows and to Shortcuts, deleting one names the workflows that use it.
   From the Finder: "Develop with alteralux…" in the right-click menu (a Services entry, no extension:
   a probe app showed an extension cannot read the app's workflows without an App Group, which needs a
   developer team), which develops them at once with the workflow chosen;
   the first time in a folder outside the library the app asks for access to it, once (the sandbox
   denies a folder beside the originals otherwise). Shortcuts gets a "Develop Photos" action with the
   same workflows.
   Done, the first part ([ADR 0013](adr/0013-workflows-are-recipes-with-their-files.md)): the Recipes and
   Workflows window (the Recipe menu, today the Recipes page, and the Window menu), with the recipes in a list and, for the one
   chosen, its film and paper, whether it adapts to each photo, Rename and Delete, and its workflows, each
   made and changed in a sheet with the export's own options and a destination (a folder of a given name
   beside the originals, or one folder chosen once); in the library, the selected photos are developed
   with a workflow from the selection's bar or a photo's menu, through the export sheet and its progress.
   A workflow only writes files: the photos keep their adjustments. Done, the second part
   ([ADR 0014](adr/0014-finder-and-shortcuts-hand-photos-to-the-app.md)), after the user tried a first
   version with a sheet and found it not immediate: a recipe is a look, and a workflow is how it is
   used (the recipe, whether it adapts to each photo, the files, their names, and beside the photos, in
   a folder beside them or in one folder). "Develop with alteralux…" in the Finder's right-click menu
   develops the selected photos at once: with the only workflow, or with the one chosen in a list at the
   pointer; the files appear without a question, and nothing beside the photos is ever replaced. A
   folder outside the library is asked for once. Shortcuts has "Develop Photos": photos and a workflow
   in, the files written out. Checked in the built app on test pictures: the entry registered with its
   Italian title, one workflow developing at once, the list with two, the permission asked once and
   kept, the files beside the photos and in a folder beside them, the app that sent them back in front.
   Then, at the user's request, invisible: a workflow can leave its format, size, file names and
   destination open, asked each time; from the Finder, a workflow that settles everything develops
   with no window and no Dock icon, and the app quits after; otherwise a small panel at the center of
   the screen asks only what is open (or makes the first workflow).
   Done, the third part ([ADR 0021](adr/0021-a-recipe-holds-its-files.md)), asked by the user on
   2026-11-24: recipe and workflow are one thing, the recipe, which holds the look and the files it
   writes (format, size, names, destination, each of them askable each time), ready from the start:
   beside the photos, at the original's size. Saving a recipe from the toolbar asks its name and shows
   the files in a line, with "Edit…"; the Recipes window changes, duplicates (for the same look in
   other files) and deletes. The library's bar has "Develop with…", the Finder's entry and the
   Shortcuts action list recipes, and with one recipe that asks nothing the Finder develops at once.
   "Adapts to each photo" is gone: a recipe saved with the exposure or the white balance on Auto
   starts each photo from its own, given in the app too. The workflows kept before become recipes at
   the first launch. Covered by tests of the model and the store; what is to be seen in the built app
   is under "Verified, and not yet verified".
   Still to be seen by the user: the action in the Shortcuts editor. Later, with a developer team:
   each recipe as an entry of the Finder's menu, through an extension.
11. **The rest of the harness**, spread over the steps above where it helps: a UI test target
   (`AccessibilityAudit`, `LayoutAudit`, `FocusOrder`) that makes the checks of step 1 permanent, then
   `SCHEME_HAS_TESTS=1` in `scripts/verify.sh`; pane measurements for `docs/LAYOUT_CONTRACT.md`;
   `/swift-harness:product-map` and `/swift-harness:audit`.
   Started on 2026-12-01 ([ADR 0031](adr/0031-ui-tests-drive-a-copy-of-the-app.md)), with the user's
   choice that the UI tests run on CI at every change and on their Mac only when they ask: a UI test
   target, `AlteraluxAppUITests`, drives a copy of the app with an identity and data of its own
   (`AlteraluxUnderTest`), which starts empty at each launch and never sees the user's library; the
   user's app launched by a test quits at once (checked on the built app). It audits each main screen for
   accessibility, and for layout at the window's smallest size in English and Italian, which measures
   the main window's panes together; it keeps two defects of step 1 fixed: several photos opened at
   once, and the menu commands with nothing to act on. `scripts/verify.sh full` runs it on CI and only
   builds it on a Mac (`VERIFY_UI_TESTS=1` runs it). Still open: the findings of its first run on CI,
   the expected Tab orders (measured there first: Keyboard navigation is off on the user's Mac, and it
   stays so), and the two commands the user runs, `/swift-harness:product-map` and
   `/swift-harness:audit`.
12. **Version 1.0**: the icon, the notarized release.

### Before step 8: the design, as the user sees it in the running app

Said on 2026-11-20 by trying step 7 in the running app, and proposed as the next piece of work, on a
branch of its own. What was said, in the order to take it:

- The library's page, drawn first as mockups the user approved. Done: the filter (All, With
  Adjustments, Discarded) in the middle of the toolbar; a Filter and Sort menu at its trailing side
  (by name, date or kind, ascending or not; RAW or the other kinds; one Finder tag), opening inside
  the window; the photos in rows that reach both edges of the grid, as in Photos, each as wide as
  its own shape, so an upright photo is no longer in a wide tile; a dot for each colored Finder tag beside a photo's name and a small mark on a discarded
  photo, which stays hidden outside its own filter; the actions on the selection in a bar floating
  over the grid; up and down arrows; under the grid, the size of the photos shown or of the selected
  ones; a rectangle dragged over the grid selects photos; a list of tags in the Finder's manner, with
  a field that narrows it and makes a tag with a color; a photo opens with the adjustments closed.
  Seen in the built app on 2026-11-20: the tag list, a new tag made with a color and written to the
  file, a photo opening without the adjustments; with real pointer events on a folder of 40 test
  pictures, a click on a photo and between them, a rectangle that scrolls the grid when held at its
  bottom edge, and the arrow keys bringing the photo they reach in sight. The date is the one the
  photo was taken (the file's for a photo that does not say), and the order and the filters (what
  is shown, the kinds, the tag) are kept between launches. Still open: one tag at a time.
- Mouse and keyboard, asked on 2026-11-20 ("everything must feel intuitive"). Done, checked in the
  built app: Shift with the arrows, Home, End, Page Up and Down in the grid; Space for Quick Look;
  Zoom In and Out and a pinch for the thumbnails; a menu on a secondary click on a photo, in the
  grid and while developing; Escape from a developed photo back to the library; the View menu's
  items for the developed photo turned off in the library; holding M shows the original while
  developing, as in Photos; typing the beginning of a name in the grid goes to that photo, as in
  the Finder. Holding M and typing a name were tried by the user in the built app. Still open: the
  pinch was not tried on a trackpad.
- The library's details, gone through with the user on 2026-11-21: the status line without the
  double-click hint; a photo's menu with everything the bar has and the Finder's actions on the
  file (Open With, Share, Duplicate, Rename, Tags with their colors, Move to Trash), Reset
  Adjustments, Rotate Left and Right (the grid's thumbnail turns with the photo), Move to Trash after
  a confirmation (undo cannot bring photos back from the Trash; the Finder can), and the number of
  photos in the titles when it acts on several; while developing, the left and right arrows go
  through the photos (the View menu's arrows never reached the app), and a click on a slider takes
  neither the arrows nor draws a focus ring (the sliders take the keys only with the system's
  Keyboard navigation on); the strip ends at the adjustments' edge instead of running on under
  their glass.
- Things that reach past the window's edge when the window is made small: to find one by one in
  the running app, at the sizes of `docs/LAYOUT_CONTRACT.md`, and fix. Checked on 2026-11-20 at the
  smallest window (900 × 600), in Italian: the develop screen with the adjustments open, the export
  sheet, the list of films, the library with its sidebar, the bar of the selection and its list of
  tags all stay inside. The user's own examples are still to be asked for.
- One look for what asks and what answers: the system's alert (bold title, wide round buttons)
  is the reference the user likes; `FormSheet` follows it. The rest of the app is to be gone
  through the same way, screen by screen, shown to the user before it is built.
- The controls the app adds to the engine's own, asked on 2026-11-21 ("rivedere i controlli extra
  che abbiamo aggiunto rispetto a spektrafilm… organizzarli meglio"). Decided with the user on
  2026-11-21 ([ADR 0016](adr/0016-develop-in-the-order-of-the-analog-process.md)): the inspector in the
  order of the analog process, Shot (what is set before the film: exposure and metering, white
  balance, lens, cropping), Film, Print, Scan. Done, the first part: the four sections, and an
  exposure that brightens (the engine's lab compensated it at the print; now a switch of the print,
  off for new photos, on for those saved before). Seen in the built app on the test card: +2 EV
  brightens it. Done, the second part: every control of spektrafilm's own interface is in
  the inspector, starting from the engine's defaults (a test compares every parameter the app sends
  with them). In view: the diffusion filter in Shot, the DIR couplers in Film, the pre-flash in Print;
  in a collapsible "More … adjustments" section under each: metering method, lens softness and the
  filter's details; grain softness and layers, halation and scatter, couplers' spread; pre-flash
  filters, glare, the paper's curves rebuilt; sharpening radius, scanner softness, white and black
  points, gamut compression, CAT16, spectral upsampling. Done, the third: from Apple's RAW decoder, noise
  reduction (luminance and color) in Shot, moiré reduction and highlight recovery under "More shot
  adjustments", each starting from the decoder's own choice for the photo's camera, shown only where
  it offers them, and left as the photo has them by a recipe (noise belongs to the sensor). Measured
  on the user's RAWs at ISO 640: the noise reduction changes the photo by 4 to 5%; the decoder's
  output was already not clipped at white, and its highlight recovery is on by default. Retouches after the scan: later.
  Done, the fourth ([ADR 0017](adr/0017-in-view-what-a-photographer-uses.md)): names a photographer
  uses, a help and a unit on every control, the modes first in every section, a governed control
  disabled in view with a line that says why, a reset and a mark of change for each section, and
  summaries that name the modes. Its "More … adjustments", some fifty controls under subheadings,
  were turned down by the user on 2026-11-23 as a sidebar that never ends.
  Done, the fifth, on the user's word of 2026-11-23
  ([ADR 0018](adr/0018-back-to-the-essential-controls.md)): the inspector follows the original
  spektrafilm: about fifteen controls in view, and every other control in a group of its kind that
  starts closed, right under its section. In view, Shot: the meter and its method, the exposure, the
  white balance and, under "Lens", the lens correction and the halation; Film: format, development,
  grain; Print: scan directly, the lab's compensation, paper, print exposure, the two filters, paper
  development; Scan: sharpening. Closed: lens blur and diffusion filter, RAW development; grain,
  halation and scatter, color separation; pre-flash, glare, paper curves; scanner, color. Measured before the cut, on a daylight RAW and a drawn night
  scene, each control at the ends of its slider: the halation's reflections and their fading, the
  glare's roughness and softness, CAT16 and the gentle gamut options changed the photo by less than
  one level in 255: candidates to remove, if the user says so. Opened for the user in the built app on 2026-11-24.
  Done, the sixth ([ADR 0019](adr/0019-highlights-and-shadows-before-the-film.md)): highlights and
  shadows before the film, as light given to or taken from one end of the scene after the meter and
  the exposure: two sliders in Shot, at first in a group of their own that starts closed. The meter is
  read first, by the engine itself through the bridge, so it does not answer the change: on a test
  scene, dimming a lamp left the rest as it was, where the engine left to meter it doubled its
  brightness. Tried by the user in the built app on 2026-11-24, who kept the two in their group, and
  on 2026-11-25 asked for them in view in Shot, under a title of their own after the exposure.
  Retouches after the scan: later.
  Done, the seventh ([ADR 0020](adr/0020-automatic-means-automatic.md)), asked by the user on
  2026-11-24: in Shot the exposure and the white balance are each a title with its "Auto" switch on
  the same row; on, nothing else is shown; off, the sliders appear, starting from what the automatic
  had chosen, so the photo does not jump. The metering method and the exposure compensation are in a
  closed group, "Meter". Not yet seen in the built app.
  Done, the eighth ([ADR 0022](adr/0022-the-automatic-modes-read-the-photo-as-shot.md)), asked by
  the user on 2026-11-25: the automatic exposure and the automatic white balance read the photo as
  it was shot, whole and with the camera's white balance, so no adjustment changes what they find:
  before, a frame or a white balance by hand moved the exposure (0.73 and 0.22 of a stop on a test
  RAW). Not yet seen in the built app.

After 1.0, in an order still to decide: the Photos integration, more of the engine's parameters behind
an "advanced" section.

Defects found on real RAW files go to step 1.

## Open questions

- **Export precision.** Upstream offers an f64 CPU build for exact parity with Python. f32 and f64 builds
  cannot share one static library, so if the difference turns out to be visible the f64 engine would ship
  as a separate helper (an XPC service) used only for export. Measured on 2026-11-24: the halation
  of the GPU backend, which the app uses for previews and exports alike, is weaker and redder than
  the CPU backend's (see "Verified, and not yet verified").
- **Photos extension.** As far as we know, Photos hands editing extensions a rendered image rather than
  the RAW original, which would lower the quality compared with the app (the app can read originals from
  the library through PhotoKit). To verify first thing when the Photos integration starts.
- **GPU texture sharing.** Previews currently travel GPU → CPU → GPU. If that becomes the bottleneck, wgpu
  can render into an `IOSurface` shared with the viewer's layer.
- **100% view.** Zooming in renders the whole photo at full resolution. The engine has no
  region-of-interest rendering yet; rendering only the visible area would make large photos much faster.
- **RAW highlights.** `CIRAWFilter` is used with its tone curve off. Whether its extended dynamic range
  setting should be raised to keep more highlight detail needs a look at real files.
- **Distribution.** The app is signed to run locally, and CI packages it as an artifact. Giving it to other
  people needs a Developer ID signature and notarization, which need an Apple developer account. The Mac
  App Store is excluded ([ADR 0001](adr/0001-reuse-the-rust-engine.md)).
- **XcodeGen projects in swift-harness.** The plugin reads build settings from a committed project file;
  here the project is generated, so the signing settings were moved to an `.xcconfig`.
