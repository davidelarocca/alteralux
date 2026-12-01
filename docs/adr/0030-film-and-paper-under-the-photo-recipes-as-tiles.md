# ADR-0030: The film and the paper are chosen under the photo, and the recipes are tiles

- Status: Accepted
- Date: 2026-12-01

## Context

The third of the three changes the user chose on 2026-12-01 with Negs as the example of intuitive
controls (ADR 0027, ADR 0029). Negs shows the film and the paper as two buttons under the photo, with a
lock "Keep paper when changing film", and its presets as a grid of tiles beside the adjustments.

In alteralux the film was the heading of the inspector (ADR 0016), the paper a pop-up button in the
Print section, and the recipes a menu of names in the toolbar (`RecipeMenu`). With the inspector closed
the film and the paper were only in the window's subtitle, and choosing a recipe meant reading names.

The user was shown a sketch with two places for the tiles: a third page of the inspector, or a panel
dropping from the toolbar's Recipe button. They chose the first, which was recommended ("Vai").

Seeing the bar, the user also turned down the zoom floating on glass over the photo's corner: "una bolla
che sembra off con tutto il resto e poi soverchia l'immagine". Of three places sketched (the bar under
the photo, the toolbar as in Preview, a smaller bubble shown only while the pointer moves), they chose
the bar ("A").

## Decision

- **A bar under the photo** (`MaterialsBar`), between the photo and the strip, shown while a photo is
  developed and hidden while it is cropped, as the strip is: the film's button ("Film" and its name),
  the lock, and the paper's button ("Paper" and its name, or "None" while the film is scanned
  directly). They are the system's buttons and toggle; where the bar is narrow the captions go first,
  then the names are shortened.
- Each button opens its list **above itself, inside the window**: the films' list as it was
  (`FilmPicker`, with its search field), and the papers' list (`PaperPicker`) in the same style: "None:
  scan the film directly", then the color papers, cinema's print films and black and white. Both are
  popovers whose arrow is moved along the button so that the list, centered on it, stays inside the bar
  (`MaterialsBar.anchor`), and whose height is capped by the room above the bar.
- **The lock** (`PaperLock`) belongs to the app, not to a photo, and is kept between launches. Open,
  choosing a film does what it did: a slide is scanned, a negative takes its profile's paper, a black
  and white negative a black and white paper. Closed, the paper stays, unless the film cannot be
  printed on it: a slide is still scanned and a black and white negative still takes a black and white
  paper (on a color one it prints orange); the paper kept comes back with the next film that can be
  printed on it. A paper chosen by hand is the one kept from then on.
- The inspector loses the film's heading and the paper's pop-up. `HeadingButton` (UI-005) has no
  other use and is retired. "Scan the film directly" stays in the Print section: it is the same
  setting as "None" in the papers' list.
- **The recipes are the inspector's third page**, "Basics | Lab | Recipes" (`RecipesPage`): each recipe
  a tile of the photo on screen as the recipe would develop it, on the photo's own white balance, lens
  correction and frame (`Recipe.applied(to:)`), in the photo's shape, with the recipe's name and its
  film and paper under it. A click gives it, as the menu did (one undo takes it back). The tile of the
  recipe whose look the photo has is outlined. A tile's menu has Edit…, Duplicate…, Delete… and Show in
  Recipes; under the tiles are Save as New Recipe… and Manage Recipes…. Tiles are made as the library's
  developed thumbnails are, and kept with them (`DevelopedThumbnails`).
- **The zoom is at the trailing end of the same bar** (`ZoomControls`), with the system's controls:
  fit and 100% in a segmented control, a step out, the scale, a step in. Its slider is gone; a mouse's
  wheel, a trackpad and the View menu's commands zoom as before. Where the bar is narrow the buttons'
  captions go first, then the zoom's steps, then the names are shortened.
- **The toolbar's Recipes and Adjustments buttons are the inspector's**, as in Keynote and Pages: each
  is on while the inspector shows its pages, shows them when pressed, and closes the inspector when they
  are already shown. The adjustments come back on their page last chosen. `RecipeMenu` is removed.

## Alternatives considered

| Option | Why not |
|---|---|
| The tiles in a panel under the Recipe button | Offered as B; it closes after each choice, so recipes are not compared one after the other |
| The film and the paper floating on glass over the photo, as the zoom | At the window's smallest size, with the inspector open, they do not fit beside the zoom |
| The film's emblem on its button | The emblem has one size, too tall for a button of the bar; a smaller one is a new variant of a shared component, left for later |
| The lock kept with each photo | Negs keeps it for the app; a photo already remembers its paper |
| A system menu for the papers | It opens downward or over the button, out of the window near its bottom edge |
| The zoom in the toolbar, as in Preview | The toolbar is full: at the window's smallest size some buttons would go to its overflow menu |
| A smaller zoom bubble shown only while the pointer moves over the photo | Still a bubble over the picture when it shows |

## Consequences

- The film and the paper are in view whether the inspector is open or not; the window's subtitle still
  names them. Nothing floats over the photo but the crop's controls while it is cropped.
- The photo is about 40 points shorter while the bar is shown.
- Each recipe tile develops the photo small once, a quarter of a second for a RAW (ADR 0025): with many
  recipes the tiles fill in over a few seconds the first time, then come from the thumbnails kept.
- ADR 0016's film heading and ADR 0027's two pages are replaced as above; their order of the process
  and their parts hold.
